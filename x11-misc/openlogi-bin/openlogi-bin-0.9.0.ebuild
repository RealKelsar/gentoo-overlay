# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit systemd udev unpacker xdg

MY_PN="${PN%-bin}"

DESCRIPTION="Local-first Logitech HID++ device control (button remap, DPI, SmartShift)"
HOMEPAGE="https://openlogi.org/ https://github.com/AprilNEA/OpenLogi"
SRC_URI="
	amd64? ( https://github.com/AprilNEA/OpenLogi/releases/download/v${PV}/${MY_PN}-v${PV}-linux-amd64.deb -> ${P}-amd64.deb )
	arm64? ( https://github.com/AprilNEA/OpenLogi/releases/download/v${PV}/${MY_PN}-v${PV}-linux-arm64.deb -> ${P}-arm64.deb )
"
S="${WORKDIR}"

LICENSE="|| ( Apache-2.0 MIT )"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
RESTRICT="bindist mirror strip"

RDEPEND="
	virtual/udev
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
	!x11-misc/openlogi
"

QA_PREBUILT="usr/bin/openlogi*"

src_install() {
	dobin usr/bin/openlogi usr/bin/openlogi-agent usr/bin/openlogi-desktop usr/bin/openlogi-overlay

	udev_dorules etc/udev/rules.d/70-openlogi.rules
	systemd_douserunit usr/lib/systemd/user/openlogi-agent.service

	insinto /usr/share
	doins -r usr/share/applications usr/share/icons
	dodoc usr/share/licenses/${MY_PN}/LICENSE-*
}

pkg_postinst() {
	xdg_pkg_postinst
	udev_reload
	elog "Enable the background agent per user with:"
	elog "  systemctl --user enable --now openlogi-agent.service"
	elog "The udev rules need the uinput module (CONFIG_INPUT_UINPUT) and logind uaccess."
	elog "Quit Solaar / Logi Options+ first: only one app can own a receiver."
}

pkg_postrm() {
	xdg_pkg_postrm
	udev_reload
}
