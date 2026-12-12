#!/usr/bin/env bash
# Adds one release to the apt, rpm and apk repositories in SITE (a checkout of
# the packages repository served on GitHub Pages) and re-signs their indexes.
#
#   VERSION      the release, e.g. 1.13.0
#   ASSETS       a folder with the release's Linux downloads
#   SITE         the packages repository checkout
#   BASE_URL     where SITE is served, e.g. https://iruora.github.io/stormix-packages
#   GPG_KEY_ID   the imported key that signs the apt and rpm indexes
#   APK_KEY_FILE optional: the abuild RSA private key (named stormix.rsa) for apk
#
# Each package keeps its KEEP (default 3) newest versions. The apk index is
# signed by index-apk.sh, which needs Alpine's tools, so it runs apart.
set -euo pipefail
here=$(cd "$(dirname "$0")/.." && pwd)
: "${VERSION:?}" "${ASSETS:?}" "${SITE:?}" "${BASE_URL:?}" "${GPG_KEY_ID:?}"
KEEP=${KEEP:-3}
ASSETS=$(cd "$ASSETS" && pwd)
SITE=$(cd "$SITE" && pwd)
work=$(mktemp -d)

keep_newest() { # keep_newest DIR GLOB
  local dir=$1 glob=$2
  # shellcheck disable=SC2086
  (cd "$dir" && ls -1 $glob 2>/dev/null | sort -V | head -n -"$KEEP" | xargs -r rm -f --)
}

# --- the CLI as .deb, .rpm and .apk -------------------------------------------
musl="$ASSETS/stormix-cli_${VERSION}_x86_64-unknown-linux-musl.tar.gz"
gnu="$ASSETS/stormix-cli_${VERSION}_x86_64-unknown-linux-gnu.tar.gz"
mkdir -p "$work/cli" "$work/out"
if [ -f "$musl" ]; then
  tar -xzf "$musl" -C "$work/cli"
  static=true
else
  # Releases before the musl build: the glibc binary (needs glibc 2.35+).
  echo "::warning::No static musl CLI in the release; the .deb and .rpm use the glibc build and no .apk is made"
  tar -xzf "$gnu" -C "$work/cli"
  static=false
fi
"$here/scripts/render.sh" "$here/nfpm/stormix-cli.yaml" "$work/nfpm.yaml" "VERSION=$VERSION" \
  "BINARY=$work/cli/stormix" "LICENSE_DIR=$work/cli" "APK_KEY_FILE=${APK_KEY_FILE:-}"
nfpm package -f "$work/nfpm.yaml" -p deb -t "$work/out/"
nfpm package -f "$work/nfpm.yaml" -p rpm -t "$work/out/"
if [ "$static" = true ] && [ -n "${APK_KEY_FILE:-}" ]; then
  nfpm package -f "$work/nfpm.yaml" -p apk -t "$work/out/"
fi

# --- apt ------------------------------------------------------------------------
apt="$SITE/apt"
mkdir -p "$apt/pool/main/stormix" "$apt/pool/main/stormix-cli" "$apt/dists/stable/main/binary-amd64"
cp "$ASSETS/Stormix_${VERSION}_amd64.deb" "$apt/pool/main/stormix/"
cp "$work"/out/*.deb "$apt/pool/main/stormix-cli/"
keep_newest "$apt/pool/main/stormix" '*.deb'
keep_newest "$apt/pool/main/stormix-cli" '*.deb'
(
  cd "$apt"
  apt-ftparchive packages pool > dists/stable/main/binary-amd64/Packages
  gzip -9nkf dists/stable/main/binary-amd64/Packages
  apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=Stormix \
    -o APT::FTPArchive::Release::Label=Stormix \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o APT::FTPArchive::Release::Components=main \
    -o APT::FTPArchive::Release::Architectures=amd64 \
    release dists/stable > "$work/Release"
  mv "$work/Release" dists/stable/Release
  gpg --batch --yes --local-user "$GPG_KEY_ID" --clearsign -o dists/stable/InRelease dists/stable/Release
  gpg --batch --yes --local-user "$GPG_KEY_ID" --armor --detach-sign -o dists/stable/Release.gpg dists/stable/Release
)

# --- rpm (dnf, yum, zypper) ---------------------------------------------------
rpm="$SITE/rpm"
mkdir -p "$rpm/x86_64/stormix" "$rpm/x86_64/stormix-cli"
cp "$ASSETS/Stormix-${VERSION}-1.x86_64.rpm" "$rpm/x86_64/stormix/"
cp "$work"/out/*.rpm "$rpm/x86_64/stormix-cli/"
keep_newest "$rpm/x86_64/stormix" '*.rpm'
keep_newest "$rpm/x86_64/stormix-cli" '*.rpm'
rm -rf "$rpm/repodata"
createrepo_c --quiet "$rpm"
gpg --batch --yes --local-user "$GPG_KEY_ID" --armor --detach-sign -o "$rpm/repodata/repomd.xml.asc" "$rpm/repodata/repomd.xml"
cat > "$rpm/stormix.repo" <<REPO
[stormix]
name=Stormix
baseurl=$BASE_URL/rpm
enabled=1
gpgcheck=0
repo_gpgcheck=1
gpgkey=$BASE_URL/stormix.asc
REPO

# --- apk (Alpine) ---------------------------------------------------------------
if ls "$work"/out/*.apk > /dev/null 2>&1; then
  mkdir -p "$SITE/apk/x86_64"
  cp "$work"/out/*.apk "$SITE/apk/x86_64/"
  keep_newest "$SITE/apk/x86_64" 'stormix-cli*.apk'
  openssl rsa -in "$APK_KEY_FILE" -pubout -out "$SITE/apk/stormix.rsa.pub" 2> /dev/null
fi

# --- keys and the landing page --------------------------------------------------
gpg --batch --yes --armor --export "$GPG_KEY_ID" > "$SITE/stormix.asc"
gpg --batch --yes --export "$GPG_KEY_ID" > "$SITE/stormix.gpg"
touch "$SITE/.nojekyll"
"$here/scripts/render.sh" "$here/site/index.html" "$SITE/index.html" "BASE_URL=$BASE_URL" "VERSION=$VERSION"
rm -rf "$work"
echo "Linux repositories updated to $VERSION"
