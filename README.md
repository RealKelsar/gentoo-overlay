# gentoo-overlay

Personal Gentoo overlay (`homelab`), testing keywords only (`~amd64`).
Use at your own risk; packages are built and used on the maintainer's
machines only.

Documentation per package: the [wiki](https://gitea.homelab.pet/tetja/gentoo-overlay/wiki)
(mirrored to the [GitHub wiki](https://github.com/RealKelsar/gentoo-overlay/wiki)).

## Packages

| Package | Notes |
|---|---|
| `sci-ml/llama-cpp` | versioned by upstream build number (`llama-cpp-13171` = tag `b13171`); two versions are kept side by side |
| `sys-boot/boot-modes` | Desktop Session / AI Worker boot modes for systemd-boot (see below) |
| `media-gfx/orcaslicer` | source build, needs the ported packages below |
| `sys-apps/candycon` | Linux console with animated backgrounds, a fork of kmscon; [setup](https://gitea.homelab.pet/tetja/candycon#install-on-gentoo) |
| `x11-themes/plasma-blue-rain` | [matrix rain wallpaper](https://gitea.homelab.pet/tetja/plasma-blue-rain) for Plasma 6 |
| `x11-themes/plasma-blue-rain-theme` | [global theme](https://gitea.homelab.pet/tetja/plasma-blue-rain-theme) with splash screen, SDDM and Plymouth; pulls in the wallpaper |
| `x11-themes/plasma-blue-rain-splash` | the splash screen alone, as on the KDE Store |
| `x11-themes/plasma-debian-swirl` | [Debian swirl wallpaper](https://gitea.homelab.pet/tetja/plasma-debian-swirl) |
| `net-irc/sabbelcore` | live, Quassel core in Rust (formerly `net-irc/quasselcore-rs`); USE `sabbelterm` adds the terminal client |
| `net-irc/sabbelgui` | live, GPUI desktop client for the Quassel core, from the same repository |

## net-irc/sabbelcore-9999, net-irc/sabbelgui-9999

Copies of `packaging/gentoo/` in the [sabbelcore repository](https://gitea.homelab.pet/tetja/sabbelcore); change both.
`profiles/updates/4Q-2026` moves an installed `net-irc/quasselcore-rs` to `net-irc/sabbelcore`. USE `qterm` is
now `sabbelterm`, and the `qtui` client is gone. Both build the `main` branch and fetch crates at unpack time. To
build a local checkout:

```sh
sudo env EGIT_OVERRIDE_REPO_TETJA_SABBELCORE=file:///path/to/checkout emerge -1 net-irc/sabbelcore
```

## sys-boot/boot-modes

Everything ships from `files/` (no `SRC_URI`), so a script change is an edit there plus a new Manifest. It needs
`sys-kernel/installkernel[uki,ukify]` and `sys-apps/systemd[boot,ukify]`.

- `61-boot-modes-profiles.install`: kernel-install plugin, runs after installkernel's `60-ukify.install` and joins an
  `ai` profile into the UKI, so systemd-boot lists `<uki>.efi@desktop` and `<uki>.efi@ai`
- `desktop.target`, `ai-worker.target`: the two modes (`llama-server` installs itself into `ai-worker.target`)
- `boot-mode` (persistent mode, or one-shot `windows`/`refind`/`firmware`; reboots), `boot-mode-switch` + `boot-mode-switch@.service` (live switch, no
  reboot), `boot-repair` (re-create firmware boot entries from Linux)
- USE `kde`: `boot-menu` and its `.desktop` file, the "Restart into..." launcher (kdialog; graceful Plasma restart)
- `restore-systemd-boot.ps1`: the same repair for Windows, installed to `/usr/share/boot-modes/`
- No `@` in names under `files/` (Manifest rejects it): `boot-mode-switch.service` is installed with
  `systemd_newunit` as `boot-mode-switch@.service`

Configuration (`/etc/kernel/uki.conf`, SDDM autologin, `loader.conf`, the polkit rule) is not part of the package; the
infra repo's `boot_modes` role deploys it, and `docs/operations/boot-modes.md` there describes the whole setup.

## sys-apps/candycon-9999

Builds the `main` branch. It has no keywords, so updates never take it. To test a local commit before it is pushed:

```sh
sudo env ACCEPT_KEYWORDS='**' EGIT_OVERRIDE_REPO_TETJA_CANDYCON=file:///path/to/candycon \
    emerge -1 =sys-apps/candycon-9999
```

Only committed changes are built, from the branch that is checked out there. `candycon --version` then shows the commit,
e.g. `v1.0.0-1-g96d5c30`. Back to the release: `emerge -1 sys-apps/candycon`. `candycon-9999.ebuild` is a copy of the
newest release ebuild, so change both.

## Usage

```
# /etc/portage/repos.conf/homelab.conf
[homelab]
location = /var/db/repos/homelab
sync-type = git
sync-uri = https://gitea.homelab.pet/tetja/gentoo-overlay.git
auto-sync = yes
```

Then `emaint sync -r homelab`. OrcaSlicer needs `x11-libs/wxGTK:3.3-gtk3[egl,...]`
from this overlay; let `emerge -pv` print the exact USE changes.

Maintainer update flow: copy the ebuild to the new version and run
`ebuild <file> manifest` (manifests are not thin, `metadata.xml` is hashed too).
Consumed by the `portage_settings` Ansible role (infra repo).

## Ported packages (from the `stuff` overlay)

`media-gfx/orcaslicer`, `x11-libs/wxGTK` (3.3 slot), `sci-libs/opencascade`
(8.x), `media-libs/draco`, `media-libs/libnoise`, `net-libs/libdatachannel`,
`net-libs/libjuice` and `eclass/wxwidgets.eclass` are ported from the `stuff`
overlay by Ivan S. Titov, with local changes (patch selection, `egl` USE on
wxGTK). Ebuilds keep their original GPL-2 headers. Remove each once the
version lands in `::gentoo`.

Agent-assisted commits carry a `Co-Authored-By` trailer. These ebuilds are
not offered to ::gentoo/GURU (Gentoo AI policy, 2024-04-14).
