# gentoo-overlay

Personal Gentoo overlay (`homelab`), testing keywords only (`~amd64`).
Use at your own risk; packages are built and used on the maintainer's
machines only.

## Packages

| Package | Notes |
|---|---|
| `sci-ml/llama-cpp` | versioned by upstream build number (`llama-cpp-12859` = tag `b12859`) |
| `x11-misc/dashpunk` | Corsair Xeneon Edge dashboard |
| `media-gfx/orcaslicer` | source build, needs the ported packages below |

## Usage

```
# /etc/portage/repos.conf/homelab.conf
[homelab]
location = /var/db/repos/homelab
sync-type = git
sync-uri = https://github.com/<user>/gentoo-overlay.git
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
