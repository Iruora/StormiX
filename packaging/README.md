# Package managers

Each stable release goes to these package managers. Nothing is built twice:
the [Packages workflow](../.github/workflows/packages.yml) takes the downloads
already attached to the GitHub release, so every channel gets the same files.

| Channel | What users run | Where it lives |
|---|---|---|
| Homebrew (macOS, Linux) | `brew install iruora/stormix/stormix` (CLI)<br>`brew install --cask iruora/stormix/stormix` (desktop app) | [`Iruora/homebrew-stormix`](https://github.com/Iruora/homebrew-stormix) |
| apt (Debian, Ubuntu) | see below, then `sudo apt-get install stormix stormix-cli` | [`Iruora/stormix-packages`](https://github.com/Iruora/stormix-packages) on GitHub Pages |
| dnf, yum, zypper (Fedora, RHEL, openSUSE) | see below, then `sudo dnf install stormix stormix-cli` | same |
| apk (Alpine) | see below, then `apk add stormix-cli` (CLI only) | same |
| Scoop (Windows) | `scoop bucket add stormix https://github.com/Iruora/scoop-stormix`<br>`scoop install stormix stormix-app` | [`Iruora/scoop-stormix`](https://github.com/Iruora/scoop-stormix) |
| winget (Windows) | `winget install Iruora.Stormix`, `winget install Iruora.Stormix.CLI` | pull requests to [`microsoft/winget-pkgs`](https://github.com/microsoft/winget-pkgs) |
| AUR (Arch) | `yay -S stormix-bin stormix-cli-bin` | [`stormix-bin`](https://aur.archlinux.org/packages/stormix-bin), [`stormix-cli-bin`](https://aur.archlinux.org/packages/stormix-cli-bin) |

`stormix` is the desktop app, `stormix-cli` the `stormix` command line. The
Linux CLI packages hold the static musl build, which runs on any distribution.

The page at <https://iruora.github.io/stormix-packages> shows the repository
setup commands for apt, dnf and apk; [`site/index.html`](site/index.html) is its template.

## When it runs

- The **Release** workflow runs it after it publishes a stable release (`publish` ticked).
- Publishing a draft release by hand on GitHub runs it too.
- **Actions > Packages > Run workflow** runs it for any published tag; `channels`
  picks some of `homebrew scoop linux winget aur`. Use this to fill the channels
  in the first time, or to retry one that failed. A rerun for the same version
  changes nothing in Homebrew, Scoop and the AUR, but opens new winget pull requests.

Pre-releases (`v1.13.0-rc.1`) never go to a package manager. A channel whose
secrets are missing is skipped with a notice, so the release itself never fails on it.

## One-time setup

Run [`setup.sh`](setup.sh) on your computer, signed in with `gh auth login`:

```sh
bash packaging/setup.sh
```

It does the steps below and skips any that are already done. By hand, they are:

1. **Create three public repositories** under your account: `homebrew-stormix`,
   `scoop-stormix` and `stormix-packages`, each with a README so `main` exists.
2. **Turn on GitHub Pages** for `stormix-packages`: Settings > Pages > Deploy from
   a branch > `main`, `/ (root)`.
3. **Add these secrets** to this repository (Settings > Secrets and variables > Actions):

| Secret | Used by | What it is |
|---|---|---|
| `PACKAGING_TOKEN` | Homebrew, Scoop, Linux | Fine-grained token with **Contents: read and write** on the three repositories above |
| `PACKAGES_GPG_PRIVATE_KEY` | apt, rpm | ASCII-armored GPG private key (RSA 4096, no passphrase) that signs the indexes |
| `PACKAGES_GPG_PASSPHRASE` | apt, rpm | Optional, only if that key has a passphrase |
| `APK_PRIVATE_KEY` | apk | RSA private key in PEM (`openssl genrsa 4096`) that signs the Alpine packages and index |
| `WINGET_TOKEN` | winget | **Classic** token with the `public_repo` scope; winget's tools do not take fine-grained ones |
| `AUR_SSH_PRIVATE_KEY` | AUR | SSH private key whose public half is on your [AUR account](https://aur.archlinux.org/account) |

4. **Run the Packages workflow** for the current release (`v1.12.0`) to fill everything in.

Keep a copy of the GPG and apk keys (`setup.sh` leaves one in
`~/.stormix-packaging-keys`). A new key means every user has to import it again.

## Notes per channel

- **Homebrew.** The formula and the cask share the name `stormix`, so the cask
  needs `--cask`. The macOS app is not notarized yet, and Homebrew 5 deprecated
  `--no-quarantine`, so the cask's caveats say how to clear the quarantine flag.
  Notarizing the app (Apple Developer ID) removes that step. Getting into
  homebrew-core or the official cask list needs notarization and more users first.
- **apt, rpm, apk.** Each package keeps its three newest versions. The
  `stormix-packages` repository is rewritten as a single commit on each
  release, so old packages do not pile up in git history past the Pages size limit.
  Releases before 1.13.0 have no static CLI, so their apk is missing and their
  `.deb`/`.rpm` CLI needs glibc 2.35 or newer.
- **winget.** Each release opens two pull requests (desktop app and CLI) from a
  fork of `microsoft/winget-pkgs` under the token's account, created on first use.
  Microsoft's bots and moderators review them; the first one for a new package
  takes longest. The manifests are in [`winget/`](winget/).
- **AUR.** The first push creates the packages on the AUR.
- **Templates.** Everything published is rendered from this folder by
  [`scripts/render.sh`](scripts/render.sh): change the templates here, never the
  generated files in the other repositories, which each release overwrites.
- **Not done yet:** crates.io (every workspace crate would have to be published
  first; `cargo install --git https://github.com/Iruora/StormiX stormix-cli` works today),
  Linux ARM builds, and submissions to the official Alpine and Debian archives.
