# Copyright 2027 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit xdg-utils

DESCRIPTION="Blue Rain global theme for KDE Plasma 6, with SDDM and Plymouth themes"
HOMEPAGE="https://gitea.homelab.pet/tetja/plasma-blue-rain-theme"
SRC_URI="https://gitea.homelab.pet/tetja/plasma-blue-rain-theme/archive/v${PV}.tar.gz -> ${P}.tar.gz"
S="${WORKDIR}/${PN}"

LICENSE="MIT GPL-2+ GPL-3 LGPL-2+ CC0-1.0"
SLOT="0"
KEYWORDS="~amd64"
IUSE="plymouth +sddm +tela"

RDEPEND="
	kde-plasma/plasma-workspace:6
	>=x11-themes/plasma-blue-rain-1.2
	plymouth? ( sys-boot/plymouth )
	sddm? (
		gui-apps/sddm
		kde-plasma/plasma-desktop:6
	)
	tela? ( x11-themes/tela-icon-theme )
"

src_install() {
	local share=/usr/share

	insinto ${share}/plasma/look-and-feel/pet.homelab.bluerain
	doins -r look-and-feel/.
	insinto ${share}/plasma/desktoptheme/BlueRain
	doins -r style/.
	insinto ${share}/aurorae/themes/BlueRain
	doins -r aurorae/.
	insinto ${share}/icons/BlueRain
	doins -r icons/.
	insinto ${share}/color-schemes
	doins BlueRain.colors
	insinto ${share}/konsole
	doins BlueRain.colorscheme

	# per user, copy or link what you want
	insinto ${share}/blue-rain
	doins -r ZSH.profile btop.theme firefox thunderbird zed

	if use sddm; then
		insinto ${share}/blue-rain/system
		doins -r system/sddm system/blue-rain.png system/blue-rain-5120x1440.png
	fi
	if use plymouth; then
		insinto ${share}/plymouth/themes/blue-rain
		doins system/plymouth/*
	fi

	dodoc README.md
}

pkg_postinst() {
	xdg_icon_cache_update

	if use sddm && [[ -z ${ROOT} ]]; then
		# generated from the installed Breeze theme
		sh "${EPREFIX}"/usr/share/blue-rain/system/sddm/make-theme.sh \
			"${EPREFIX}"/usr/share/sddm/themes/blue-rain \
			"${EPREFIX}"/usr/share/blue-rain/system/blue-rain.png ||
			ewarn "The SDDM theme was not generated"
		elog "SDDM: set Current=blue-rain in the [Theme] section of sddm.conf."
		elog "Emerge this package again after a Plasma update."
	fi
	use plymouth && elog "Plymouth: plymouth-set-default-theme blue-rain, then rebuild the initramfs."
	elog "Pick the global theme Blue Rain in System Settings."
}

pkg_postrm() {
	xdg_icon_cache_update
	# the generated SDDM theme is not owned by the package
	if [[ -z ${REPLACED_BY_VERSION} && -z ${ROOT} ]]; then
		rm -rf "${EPREFIX}"/usr/share/sddm/themes/blue-rain
	fi
}
