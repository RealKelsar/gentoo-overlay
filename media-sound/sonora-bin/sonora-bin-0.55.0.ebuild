# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop shell-completion xdg

MY_PN="${PN%-bin}"

DESCRIPTION="Native music player for Spotify, Apple Music, YouTube Music, Tidal, Jellyfin, ..."
HOMEPAGE="https://sonorahq.org/ https://github.com/sonorahq/sonora"
SRC_URI="
	https://github.com/sonorahq/${MY_PN}/archive/refs/tags/v${PV}.tar.gz -> ${MY_PN}-${PV}.tar.gz
	amd64? ( https://github.com/sonorahq/${MY_PN}/releases/download/v${PV}/${MY_PN}-v${PV}-x86_64-unknown-linux-gnu -> ${MY_PN}-${PV}-amd64 )
	arm64? ( https://github.com/sonorahq/${MY_PN}/releases/download/v${PV}/${MY_PN}-v${PV}-aarch64-unknown-linux-gnu -> ${MY_PN}-${PV}-arm64 )
	https://github.com/sonorahq/${MY_PN}/releases/download/v${PV}/${MY_PN}-v${PV}-licenses.tar.gz -> ${MY_PN}-${PV}-licenses.tar.gz
"
S="${WORKDIR}/${MY_PN}-${PV}"

# Binary bundles statically linked Rust dependencies
LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="-* ~amd64 ~arm64"
RESTRICT="bindist mirror strip"

RDEPEND="
	dev-libs/wayland
	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/vulkan-loader
	sys-apps/dbus
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
	!media-sound/sonora
"

QA_PREBUILT="usr/bin/sonora"

src_unpack() {
	unpack "${MY_PN}-${PV}.tar.gz"
	mkdir "${WORKDIR}/licenses" || die
	cd "${WORKDIR}/licenses" || die
	unpack "${MY_PN}-${PV}-licenses.tar.gz"
}

src_install() {
	newbin "${DISTDIR}/${MY_PN}-${PV}-${ARCH}" ${MY_PN}

	local shell
	for shell in bash zsh fish; do
		"${ED}/usr/bin/${MY_PN}" completions ${shell} > "${T}/completion.${shell}" || die
	done
	newbashcomp "${T}/completion.bash" ${MY_PN}
	newzshcomp "${T}/completion.zsh" _${MY_PN}
	newfishcomp "${T}/completion.fish" ${MY_PN}.fish

	domenu assets/linux/sonora.desktop
	doicon -s scalable assets/linux/sonora.svg
	local icon size
	for icon in assets/linux/icons/hicolor/*/apps/sonora.png; do
		size=${icon#assets/linux/icons/hicolor/}
		size=${size%%/*}
		doicon -s "${size%%x*}" "${icon}"
	done

	insinto /usr/share/licenses/${MY_PN}
	doins -r "${WORKDIR}"/licenses/.
}
