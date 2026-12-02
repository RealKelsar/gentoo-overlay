# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..15} )

inherit desktop python-single-r1 udev

# Upstream has no tags or releases: pin the commit (2026-07-12).
COMMIT="50c169e768462e4ed869486c203c59eeb8c53030"

DESCRIPTION="Fullscreen touch dashboard (cyberdeck) for the Corsair Xeneon Edge"
HOMEPAGE="https://github.com/karubits/dashpunk"
SRC_URI="https://github.com/karubits/dashpunk/archive/${COMMIT}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}-${COMMIT}"

# Code GPL-3, bundled fonts (Orbitron, Rajdhani, Share Tech Mono, Antonio) OFL-1.1
LICENSE="GPL-3 OFL-1.1"
SLOT="0"
KEYWORDS="~amd64"
RESTRICT="test"

REQUIRED_USE="${PYTHON_REQUIRED_USE}"

RDEPEND="
	${PYTHON_DEPS}
	$(python_gen_cond_dep '
		dev-python/psutil[${PYTHON_USEDEP}]
		dev-python/pygobject:3[${PYTHON_USEDEP}]
		dev-python/python-dateutil[${PYTHON_USEDEP}]
	')
	gui-libs/gtk:4[introspection,wayland]
	net-libs/webkit-gtk:6[introspection]
	media-libs/libpulse
	net-misc/iputils
"

src_install() {
	insinto /usr/share/${PN}
	doins -r src ui config.example.toml
	python_optimize "${ED}/usr/share/${PN}/src"

	# main.py resolves ui/ relative to the source tree, so keep the layout.
	cat > "${T}/${PN}" <<-EOF || die
		#!/bin/sh
		export PYTHONPATH="${EPREFIX}/usr/share/${PN}/src\${PYTHONPATH:+:\${PYTHONPATH}}"
		exec ${EPYTHON} -m dashpunk "\$@"
	EOF
	dobin "${T}/${PN}"

	# Hide the panel's mouse-emulation HID interface from libinput.
	udev_dorules udev/99-xeneon-edge-touch.rules

	make_desktop_entry "${PN}" "Dashpunk" utilities-system-monitor "System;Monitor;"

	dodoc README.md FEATURES.md docs/TOUCHSCREEN.md
}

pkg_postinst() {
	udev_reload
	elog "Config: ~/.config/dashpunk/config.toml (see /usr/share/${PN}/config.example.toml)."
	elog "Set [display] connector to the Edge's output (e.g. DP-4), it defaults to DP-2."
	elog "Touch needs mapping to the Edge output in the compositor, see"
	elog "/usr/share/doc/${PF}/TOUCHSCREEN.md*. Replug the Edge's USB cable once so"
	elog "the udev rule applies."
}

pkg_postrm() {
	udev_reload
}
