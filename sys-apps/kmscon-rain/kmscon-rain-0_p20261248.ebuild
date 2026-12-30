# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit meson flag-o-matic toolchain-funcs

COMMIT="dcf2b6802ff450603644f8143fb1c87fa4465e79"

DESCRIPTION="kmscon fork with Blue Rain background behind the terminal text"
HOMEPAGE="https://gitea.homelab.pet/tetja/kmscon-rain"
SRC_URI="https://gitea.homelab.pet/tetja/kmscon-rain/archive/${COMMIT}.tar.gz -> ${P}.tar.gz"
LICENSE="MIT LGPL-2.1 BSD-2"
SLOT="0"
KEYWORDS="~amd64"

IUSE="dbus debug +drm +fbdev +freetype +gles2 libseat +pango test"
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

S="${WORKDIR}/${PN}"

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
}

pkg_postinst() {
	ewarn "The Blue Rain background is enabled by default in the gltex"
	ewarn "renderer. Disable it with --no-rain or tune it with"
	ewarn "--rain-color / --rain-brightness / --rain-cell / --rain-logo."
}
