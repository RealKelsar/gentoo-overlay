# Copyright 2027 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop optfeature unpacker xdg

MY_PN="${PN%-bin}"

DESCRIPTION="Desktop application for Claude.ai (repackaged official Debian build)"
HOMEPAGE="https://claude.ai/"
BASE_URI="https://downloads.claude.ai/${MY_PN}/apt/stable/pool/main/c/${MY_PN}"
SRC_URI="amd64? ( ${BASE_URI}/${MY_PN}_${PV}_amd64.deb )"
S="${WORKDIR}"

LICENSE="all-rights-reserved"
SLOT="0"
KEYWORDS="-* ~amd64"
RESTRICT="bindist mirror strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	app-crypt/libsecret
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/mesa
	media-video/pipewire
	net-print/cups
	sys-apps/dbus
	sys-apps/util-linux
	sys-apps/xdg-desktop-portal
	x11-libs/cairo
	x11-libs/gtk+:3
	x11-libs/libdrm
	x11-libs/libnotify
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libxkbcommon
	x11-libs/libXrandr
	x11-libs/libXtst
	x11-libs/pango
	x11-misc/xdg-utils
"

QA_PREBUILT="usr/lib/claude-desktop/*"

src_install() {
	dodir /usr/lib /usr/bin
	cp -a usr/lib/${MY_PN} "${ED}/usr/lib/" || die
	dosym ../lib/${MY_PN}/${MY_PN} /usr/bin/${MY_PN}

	domenu usr/share/applications/com.anthropic.Claude.desktop
	insinto /usr/share/icons
	doins -r usr/share/icons/hicolor
	insinto /usr/share/mime/packages
	doins usr/lib/${MY_PN}/resources/linux-mime/com.anthropic.Claude.xml
}

pkg_postinst() {
	xdg_pkg_postinst
	optfeature "Cowork virtual machines" "app-emulation/qemu sys-firmware/edk2-bin"
}
