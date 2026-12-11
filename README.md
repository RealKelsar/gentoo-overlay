# gentoo-overlay

Homelab Gentoo overlay (`homelab`). Currently: `sci-ml/llama-cpp`, versioned by
the upstream build number (`llama-cpp-12859` = tag `b12859`).

Update: copy the ebuild to the new build number, run `ebuild <file> manifest`.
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
