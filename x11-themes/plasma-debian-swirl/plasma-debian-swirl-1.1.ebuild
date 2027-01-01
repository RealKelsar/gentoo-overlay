# Copyright 2027 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Animated Debian swirl wallpaper for KDE Plasma 6"
HOMEPAGE="https://gitea.homelab.pet/tetja/plasma-debian-swirl"
SRC_URI="https://gitea.homelab.pet/tetja/plasma-debian-swirl/releases/download/v1.1/plasma-debian-swirl-${PV}.tar.gz"
S="${WORKDIR}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="kde-plasma/plasma-workspace:6"

src_install() {
	insinto /usr/share/plasma/wallpapers/pet.homelab.debianswirl
	doins -r metadata.json contents
	dodoc README.md
}
