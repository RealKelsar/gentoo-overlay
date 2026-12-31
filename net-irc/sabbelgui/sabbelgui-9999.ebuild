# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v3 only

EAPI=8

# Live ebuild for sabbelgui, the GPUI desktop client (tools/sabbelgui in the sabbelcore repository; ADR 0278).
# Like net-irc/sabbelcore next to it: the crates.io tree is fetched and vendored at unpack time by
# cargo_live_src_unpack. tools/sabbelgui is its own cargo workspace with its own Cargo.lock (ADR 0161 amendment 2),
# so the unpack, the build and the licence bundle all name tools/sabbelgui/Cargo.toml.
# With FEATURES=network-sandbox the fetch step needs the network, so opt out of that sandbox (harmless when
# the feature is off, which is the default).
RESTRICT="network-sandbox"

# cargo vendors the dev dependencies too, and the eclass checks every vendored Cargo.toml: the highest
# rust-version there is 1.94 (sqlx, a dev dependency of the sabbel-store test seeding); the normal graph's highest
# is 1.92 (oo7). GPUI declares none and was built with 1.100 (docs/qgui/spike.md).
# RUST_MIN_VER is @PRE_INHERIT (rust.eclass:136-141): rust.eclass builds the Rust BDEPEND when it is inherited, so
# the assignment must stay above `inherit` (check.sh fails when it does not).
RUST_MIN_VER="1.94.0"

inherit cargo git-r3 xdg

DESCRIPTION="Desktop client for the Quassel IRC core (GPUI, wire-compatible with the 0.14 protocol)"
HOMEPAGE="https://gitea.homelab.pet/tetja/sabbelcore"

# The repository is PUBLIC since 2026-12-05: the anonymous https URI works without a deploy key.
EGIT_REPO_URI="https://gitea.homelab.pet/tetja/sabbelcore.git"

# sabbelgui itself is GPL-3.0-only. The crates compiled into it are permissive or weak-copyleft and GPL-3 compatible;
# their texts are installed as share/licenses/sabbelgui/THIRD-PARTY-LICENSES (docs/qgui/licences.md). A live ebuild
# cannot enumerate them before src_unpack, the same known limitation as net-irc/sabbelcore.
LICENSE="GPL-3"
SLOT="0"
KEYWORDS=""
PROPERTIES="live"
# keyring: a Secret Service provider, so "Remember password" can store the core password. Without one the
# password is asked on every start.
IUSE="keyring"

# GPUI links libxcb and libxkbcommon(-x11) and loads the rest at run time (docs/qgui/spike.md, strings of the
# binary): libwayland-client/-egl, libvulkan or libEGL, fontconfig, freetype.
RDEPEND="
	dev-libs/wayland
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libglvnd
	media-libs/vulkan-loader
	x11-libs/libxcb
	x11-libs/libxkbcommon[X,wayland]
	keyring? ( virtual/secret-service )
"
BDEPEND="dev-lang/python"

QA_FLAGS_IGNORED="usr/bin/sabbelgui"
QA_PRESTRIPPED="usr/bin/sabbelgui"

pkg_setup() {
	rust_pkg_setup
}

src_unpack() {
	git-r3_src_unpack
	cargo_live_src_unpack "${S}/tools/sabbelgui/Cargo.toml"
}

src_configure() {
	# cargo.eclass forwards these args to every cargo call of the later phases.
	cargo_src_configure --manifest-path "${S}/tools/sabbelgui/Cargo.toml" --bin sabbelgui
}

src_compile() {
	# The `dist` profile (lto = "fat", strip = "symbols", ADR 0278) is not cargo_src_compile's `--release`.
	export CARGO_TARGET_DIR="${WORKDIR}/sabbelgui-target"
	cargo_env "${CARGO}" build --profile dist "${ECARGO_ARGS[@]}" || die "cargo build failed"

	# The licence bundle of the Linux build, from the vendored sources (ADR 0277).
	cargo_env "${S}/tools/sabbelgui/scripts/third-party-licences.sh" linux "${WORKDIR}/THIRD-PARTY-LICENSES" \
		|| die "third-party-licences.sh failed"
}

# No src_test: the sabbelgui tests need a display stack, a built sabbelcore and loopback IRC; run them from a
# checkout (docs/qgui.md).

src_install() {
	# packaging/sabbelgui/names.sh is the one place for the binary, desktop file, icon and package names.
	. "${S}/packaging/sabbelgui/names.sh" || die

	# The same installer as the tarball and check.sh: bin, share/applications, share/metainfo, share/icons,
	# share/licenses/${PACKAGE_NAME}/{LICENSE,THIRD-PARTY-LICENSES}.
	DESTDIR="${D}" PREFIX="${EPREFIX}/usr" \
		SABBELGUI_BIN="${CARGO_TARGET_DIR}/dist/${BINARY_NAME}" \
		SABBELGUI_LICENSES="${WORKDIR}/THIRD-PARTY-LICENSES" \
		"${S}/packaging/sabbelgui/linux/install.sh" || die "install.sh failed"
}

pkg_postinst() {
	xdg_pkg_postinst
	use keyring || elog "Without USE=keyring no Secret Service provider is pulled in: sabbelgui then asks for the core password on every start."
}
