# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v3 only

EAPI=8

# Live ebuild: the whole crates.io tree is fetched at build time by
# cargo_live_src_unpack (no vendored tarball). If the operator enables
# FEATURES=network-sandbox, the fetch/vendor steps in src_unpack need the
# network, so opt out of that sandbox for this package. (Harmless when the
# feature is off, which is the default.)
RESTRICT="network-sandbox"

# rust-toolchain.toml tracks floating `stable` and is deliberately NOT pinned
# here (portage's rust eclass picks the slot). The minimum is the highest
# rust-version in the locked tree: sqlx-postgres / sqlx-sqlite 0.8 (the
# sabbel-store backends) declare 1.94 (`cargo metadata --locked`).
# RUST_MIN_VER is @PRE_INHERIT (rust.eclass): it must stay above `inherit`,
# otherwise the eclass builds its BDEPEND from its own default.
RUST_MIN_VER="1.94.0"

inherit cargo git-r3 systemd

DESCRIPTION="Quassel core server reimplemented in Rust (wire- and DB-compatible with the 0.14 client)"
HOMEPAGE="https://gitea.homelab.pet/tetja/sabbelcore"

# The repository is PUBLIC since 2026-12-05, so the anonymous https URI works
# without any deploy key. If it ever becomes private again, switch to
# ssh://git@gitea-ssh.homelab.pet:2222/tetja/sabbelcore.git and provision
# an infra key on the build host (see packaging/gentoo/README.md).
EGIT_REPO_URI="https://gitea.homelab.pet/tetja/sabbelcore.git"

LICENSE="GPL-3"
# NOTE: dependent crate licenses are NOT enumerated here. A live ebuild cannot
# know the crate tree before src_unpack fetches it; this is a known limitation
# of this draft (a future versioned ebuild should list them, cf.
# app-admin/vaultwarden). Tracked in docs/decisions/0096.

SLOT="0"
KEYWORDS=""
PROPERTIES="live"
# server: the sabbelcore daemon (default). sabbelterm: terminal client.
# tools: wire-capture helpers (sabbelproxy, sabbel-dump). bench: perfbench,
# gen-backlog, fake-ircd (synthetic-data benchmark + test harness, dev only).
# keyring / libnotify: optional runtime helpers sabbelterm shells out to.
IUSE="+server sabbelterm tools bench keyring libnotify"
REQUIRED_USE="
	|| ( server sabbelterm tools bench )
	keyring? ( sabbelterm )
	libnotify? ( sabbelterm )
"

# sqlx talks to PostgreSQL and SQLite in pure Rust (no libpq / libsqlite3
# linkage), so the binary has no database client libraries to depend on.
RDEPEND="
	server? (
		acct-group/quassel
		acct-user/quassel
	)
	keyring? ( app-crypt/libsecret )
	libnotify? ( x11-libs/libnotify )
"
# src_install chowns /etc/sabbelcore to root:quassel, so the group must exist
# before this package builds, not only at run time (as in net-irc/quassel).
DEPEND="
	server? (
		acct-group/quassel
		acct-user/quassel
	)
"
BDEPEND=""

QA_FLAGS_IGNORED="usr/bin/${PN}"
QA_PRESTRIPPED="usr/bin/${PN}"

pkg_setup() {
	rust_pkg_setup
}

src_unpack() {
	git-r3_src_unpack
	cargo_live_src_unpack
}

src_configure() {
	# Build only the selected components: the workspace also contains dev
	# tools that must not end up in the image unless asked for. cargo.eclass
	# forwards these args to cargo in every phase. No --frozen needed:
	# Cargo.lock contains no git dependencies.
	local -a args=()
	use server && args+=( -p sabbel-core )
	use sabbelterm && args+=( -p sabbelterm )
	if use tools; then
		args+=( -p sabbelproxy -p sabbel-dump )
	fi
	if use bench; then
		args+=( -p perfbench -p gen-backlog -p fake-ircd )
	fi
	cargo_src_configure "${args[@]}"
}

src_compile() {
	cargo_src_compile
}

# No src_test: the crate's test suite includes differential harnesses that
# drive the reference Quassel core (reference-core/) and a fake ircd; they are
# not self-contained for an emerge src_test. Run them via `just check` in a
# checkout instead.

src_install() {
	local bin
	local -a bins=()
	use server && bins+=( sabbelcore )
	use sabbelterm && bins+=( sabbelterm )
	use tools && bins+=( sabbelproxy sabbel-dump )
	use bench && bins+=( perfbench gen-backlog fake-ircd )
	for bin in "${bins[@]}"; do
		dobin "$(cargo_target_dir)/${bin}"
	done

	if use server; then
		systemd_newunit "${FILESDIR}"/sabbelcore.service sabbelcore.service

		# Configuration directory: shipped read-only at runtime (the unit uses
		# ProtectSystem=strict). Ownership by the service group lets
		# sabbelcore read sabbelcore.toml (which carries the DB
		# credentials, never the unit).
		keepdir /etc/sabbelcore
		fowners root:quassel /etc/sabbelcore
		fperms 0750 /etc/sabbelcore
		insopts -m0640 -gquassel
		insinto /etc/sabbelcore
		newins "${FILESDIR}"/sabbelcore.toml sabbelcore.toml
	fi

	einstalldocs
	use sabbelterm && dodoc docs/qterm.md
}

pkg_postinst() {
	use server || return 0

	elog "sabbelcore runs as the existing quassel user and group"
	elog "(acct-user/quassel, shared with net-irc/quassel). Do not run both"
	elog "cores on the same port at the same time."
	elog ""
	elog "Configuration: /etc/sabbelcore/sabbelcore.toml (DB credentials"
	elog "belong in that file, never in the unit). The unit runs the core with"
	elog "--configdir=/etc/sabbelcore under ProtectSystem=strict, so /etc"
	elog "is read-only at runtime. The shipped sabbelcore.toml therefore"
	elog "selects the SQLite backend and points sqlite_path at the state"
	elog "directory up front (F-75 / D2-04):"
	elog ""
	elog "  backend = \"sqlite\""
	elog "  sqlite_path = \"/var/lib/sabbelcore/quassel-storage.sqlite\""
	elog ""
	elog "so a default install works without editing anything (the built-in"
	elog "default sqlite path would be inside the read-only config dir and"
	elog "fail to open). For PostgreSQL, uncomment backend = \"postgres\" in"
	elog "the toml and set the pg_* keys there."
	elog ""
	elog "First admin user: on a fresh database the setup wizard (first Quassel"
	elog "client connection) creates it together with the schema - --add-user"
	elog "only runs on an already configured core (upstream core.cpp:192-201)."
	elog "To add further users once the core is configured:"
	elog ""
	elog "  # runuser -u quassel -- /usr/bin/sabbelcore \\"
	elog "        --configdir=/etc/sabbelcore --add-user"
	elog ""
	elog "Then start the service:"
	elog "  # systemctl enable --now sabbelcore.service"
}
