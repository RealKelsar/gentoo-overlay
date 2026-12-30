# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson flag-o-matic toolchain-funcs

DESCRIPTION="Linux console with animated backgrounds, a fork of kmscon"
HOMEPAGE="https://gitea.homelab.pet/tetja/candycon"

# candycon-9999.ebuild is a copy of the newest release, keep them the same
if [[ ${PV} == 9999 ]]; then
	inherit git-r3
	EGIT_REPO_URI="https://gitea.homelab.pet/tetja/candycon.git"
else
	SRC_URI="https://gitea.homelab.pet/tetja/candycon/releases/download/v${PV}/${P}.tar.gz"
	KEYWORDS="~amd64"
fi

LICENSE="MIT LGPL-2.1 BSD-2"
SLOT="0"

IUSE="dbus debug +drm +fbdev +freetype +gles2 libseat +pango +terminfo test"
RESTRICT="!test? ( test )"

DEPEND=">=dev-libs/libtsm-4.8.0:=
	media-libs/libglvnd
	>=virtual/udev-172
	virtual/zlib:=
	x11-libs/libxkbcommon
	dbus? ( sys-apps/dbus )
	drm? ( x11-libs/libdrm
		>=media-libs/mesa-8.0.3[egl(+),gbm(+)] )
	freetype? (
		>=media-libs/fontconfig-2.16.0 media-libs/freetype )
	libseat? ( sys-auth/seatd )
	pango? ( x11-libs/pango dev-libs/glib:2 )"
RDEPEND="${DEPEND}
	x11-misc/xkeyboard-config"
BDEPEND="virtual/pkgconfig"

REQUIRED_USE="drm? ( gles2 )"

src_prepare() {
	default
	export CC_FOR_BUILD="$(tc-getBUILD_CC)"
}

src_configure() {
	# kmscon sets -ffast-math unconditionally
	strip-flags

	local emesonargs=(
		-Ddocs=disabled
		$(meson_use debug)
		$(meson_feature libseat)
		$(meson_feature fbdev video_fbdev)
		$(meson_feature drm video_drm2d)
		$(meson_feature drm video_drm3d)
		-Dfont_psf=enabled
		-Dfont_unifont=enabled
		$(meson_feature freetype font_freetype)
		$(meson_feature pango font_pango)
		$(meson_feature gles2 renderer_gltex)
		$(meson_use test tests)
		$(meson_feature dbus)
	)

	meson_src_configure
}

src_install() {
	meson_src_install

	# TERM=kmscon
	use terminfo || rm -r "${ED}"/usr/share/terminfo || die

	dodoc NEWS.md docs/backgrounds.md docs/graphics.md
	keepdir /etc/candycon/backgrounds
}

pkg_postinst() {
	elog "Choose the background with background=rain, plasma, stars, grid, none"
	elog "or your own shader file in /etc/candycon/candycon.conf."
	elog "List all with their options: candycon --list-backgrounds"
}
