#!/usr/bin/env bash
# One-time setup for the Packages workflow. Run it on your own computer, signed
# in to GitHub with `gh auth login` as the owner of the Stormix repository:
#
#   bash packaging/setup.sh
#
# It creates the public repositories the package managers read, makes the
# signing keys, and stores them as secrets of the Stormix repository. A secret
# that already exists is left alone, so running it again is safe. It needs gh,
# gpg, openssl and ssh-keygen. Copies of the keys go to ~/.stormix-packaging-keys.
set -euo pipefail

repo=${STORMIX_REPO:-Iruora/StormiX}
owner=${repo%%/*}
keys="$HOME/.stormix-packaging-keys"
mkdir -p "$keys" && chmod 700 "$keys"

has_secret() { gh secret list -R "$repo" --json name --jq '.[].name' | grep -qx "$1"; }
step() { printf '\n== %s\n' "$*"; }

step "Public repositories"
for name in homebrew-stormix scoop-stormix stormix-packages; do
  if gh repo view "$owner/$name" > /dev/null 2>&1; then
    echo "$owner/$name exists"
  else
    gh repo create "$owner/$name" --public --add-readme \
      --description "Stormix packages (updated by the Packages workflow in $repo)"
  fi
done

step "GitHub Pages for $owner/stormix-packages (the apt, rpm and apk repositories)"
if gh api "repos/$owner/stormix-packages/pages" > /dev/null 2>&1; then
  echo "Pages already on"
else
  gh api --method POST "repos/$owner/stormix-packages/pages" -f "source[branch]=main" -f "source[path]=/" > /dev/null
  echo "Pages on: https://$(tr '[:upper:]' '[:lower:]' <<< "$owner").github.io/stormix-packages"
fi

step "GPG key that signs the apt and rpm indexes"
if has_secret PACKAGES_GPG_PRIVATE_KEY; then
  echo "PACKAGES_GPG_PRIVATE_KEY already set"
else
  export GNUPGHOME="$keys/gnupg"
  mkdir -p "$GNUPGHOME" && chmod 700 "$GNUPGHOME"
  gpg --batch --passphrase '' --quick-gen-key "Stormix packages <$owner@users.noreply.github.com>" rsa4096 sign never
  gpg --batch --armor --export-secret-keys > "$keys/packages-gpg-private.asc"
  gh secret set PACKAGES_GPG_PRIVATE_KEY -R "$repo" < "$keys/packages-gpg-private.asc"
  unset GNUPGHOME
fi

step "RSA key that signs the Alpine (apk) packages"
if has_secret APK_PRIVATE_KEY; then
  echo "APK_PRIVATE_KEY already set"
else
  openssl genrsa -out "$keys/stormix.rsa" 4096 2> /dev/null
  gh secret set APK_PRIVATE_KEY -R "$repo" < "$keys/stormix.rsa"
fi

step "SSH key for the AUR"
if has_secret AUR_SSH_PRIVATE_KEY; then
  echo "AUR_SSH_PRIVATE_KEY already set"
else
  ssh-keygen -q -t ed25519 -N '' -C "stormix-aur" -f "$keys/aur"
  gh secret set AUR_SSH_PRIVATE_KEY -R "$repo" < "$keys/aur"
  echo "Add this public key to your AUR account (https://aur.archlinux.org/account, \"SSH Public Key\"):"
  cat "$keys/aur.pub"
fi

step "Token that pushes to the tap, the bucket and the packages repository"
if has_secret PACKAGING_TOKEN; then
  echo "PACKAGING_TOKEN already set"
else
  cat << MSG
Create a fine-grained token at https://github.com/settings/personal-access-tokens/new
  Repository access: only $owner/homebrew-stormix, $owner/scoop-stormix, $owner/stormix-packages
  Permissions: Contents read and write
MSG
  gh secret set PACKAGING_TOKEN -R "$repo"
fi

step "Token for winget pull requests"
if has_secret WINGET_TOKEN; then
  echo "WINGET_TOKEN already set"
else
  cat << MSG
Create a classic token at https://github.com/settings/tokens/new with the public_repo scope
(winget's tools do not take fine-grained tokens). Paste it, or press Ctrl+D to skip winget for now.
MSG
  gh secret set WINGET_TOKEN -R "$repo" || echo "Skipped"
fi

step "Done"
cat << MSG
Fill every channel in with the current release:
  gh workflow run packages.yml -R $repo -f tag=$(gh release view -R "$repo" --json tagName --jq .tagName)
Keep $keys somewhere safe: changing the GPG or apk key later means every user imports the new one.
MSG
