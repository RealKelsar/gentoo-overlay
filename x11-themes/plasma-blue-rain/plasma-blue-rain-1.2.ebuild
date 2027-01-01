# Copyright 2027 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Matrix rain as an animated wallpaper for KDE Plasma 6"
HOMEPAGE="https://gitea.homelab.pet/tetja/plasma-blue-rain"
SRC_URI="https://gitea.homelab.pet/tetja/plasma-blue-rain/releases/download/v1.2/plasma-blue-rain-${PV}.tar.gz"
S="${WORKDIR}"

LICENSE="MIT OFL-1.1 BitstreamVera CC-BY-SA-4.0"
SLOT="0"
KEYWORDS="~amd64"

RDEPEND="kde-plasma/plasma-workspace:6"

src_install() {
	insinto /usr/share/plasma/wallpapers/pet.homelab.bluerain
	doins -r metadata.json contents
	dodoc README.md
}
