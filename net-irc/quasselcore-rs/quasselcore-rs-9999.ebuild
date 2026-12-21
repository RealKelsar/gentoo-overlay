# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v3 only

EAPI=8

# Live ebuild: the whole crates.io tree is fetched at build time by
# cargo_live_src_unpack (no vendored tarball). If the operator enables
# FEATURES=network-sandbox, the fetch/vendor steps in src_unpack need the
# network, so opt out of that sandbox for this package. (Harmless when the
# feature is off, which is the default.)
RESTRICT="network-sandbox"

inherit cargo git-r3 systemd

DESCRIPTION="Quassel core server reimplemented in Rust (wire- and DB-compatible with the 0.14 client)"
HOMEPAGE="https://gitea.homelab.pet/tetja/quasselcore-rs"

# The repository is PUBLIC since 2026-12-05, so the anonymous https URI works
# without any deploy key. If it ever becomes private again, switch to
# ssh://git@gitea-ssh.homelab.pet:2222/tetja/quasselcore-rs.git and provision
# an infra key on the build host (see packaging/gentoo/README.md).
EGIT_REPO_URI="https://gitea.homelab.pet/tetja/quasselcore-rs.git"

LICENSE="GPL-3"
# NOTE: dependent crate licenses are NOT enumerated here. A live ebuild cannot
# know the crate tree before src_unpack fetches it; this is a known limitation
# of this draft (a future versioned ebuild should list them, cf.
# app-admin/vaultwarden). Tracked in docs/decisions/0096.

SLOT="0"
KEYWORDS=""
PROPERTIES="live"
# server: the quasselcore-rs daemon (default). qterm / qtui: terminal clients.
# tools: wire-capture helpers (qproxy, quassel-dump). bench: perfbench,
# gen-backlog, fake-ircd (synthetic-data benchmark + test harness, dev only).
# keyring / libnotify: optional runtime helpers qterm shells out to.
IUSE="+server qterm qtui tools bench keyring libnotify"
REQUIRED_USE="
	|| ( server qterm qtui tools bench )
	keyring? ( qterm )
	libnotify? ( qterm )
"

# sqlx talks to PostgreSQL and SQLite in pure Rust (no libpq / libsqlite3
# linkage), so the binary has no database client libraries to depend on.
RDEPEND="
	keyring? ( app-crypt/libsecret )
	libnotify? ( x11-libs/libnotify )
"
BDEPEND=""

# rust-toolchain.toml tracks floating `stable` and is deliberately NOT pinned
# here (portage's rust-toolchain eclass picks the slot). The minimum is the
# edition-2024 floor (1.85) raised by the locked production dependency tree:
# encoding_rs 0.8.44 (via quassel-irc, a quassel-core dependency) declares
# rust-version 1.88. Verified against Cargo.lock + the crates.io registry
# metadata; see docs/decisions/0096.
RUST_MIN_VER="1.88.0"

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
	use server && args+=( -p quassel-core )
	use qterm && args+=( -p qterm )
	use qtui && args+=( -p qtui )
	if use tools; then
		args+=( -p qproxy -p quassel-dump )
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
	use server && bins+=( quasselcore-rs )
	use qterm && bins+=( qterm )
	use qtui && bins+=( qtui )
	use tools && bins+=( qproxy quassel-dump )
	use bench && bins+=( perfbench gen-backlog fake-ircd )
	for bin in "${bins[@]}"; do
		dobin "$(cargo_target_dir)/${bin}"
	done

	if use server; then
		systemd_newunit "${FILESDIR}"/quasselcore-rs.service quasselcore-rs.service

		# Configuration directory: shipped read-only at runtime (the unit uses
		# ProtectSystem=strict). Ownership by the service group lets
		# quasselcore-rs read quasselcore.toml (which carries the DB
		# credentials, never the unit).
		keepdir /etc/quasselcore-rs
		fowners root:quasselcore-rs /etc/quasselcore-rs
		fperms 0750 /etc/quasselcore-rs
		insopts -m0640 -gquasselcore-rs
		insinto /etc/quasselcore-rs
		newins "${FILESDIR}"/quasselcore.toml quasselcore.toml
	fi

	einstalldocs
	use qterm && dodoc docs/qterm.md
}

pkg_postinst() {
	use server || return 0

	elog "quasselcore-rs expects a dedicated system user/group. This package"
	elog "deliberately does not depend on acct-user/acct-group (not packaged"
	elog "yet); create the account once, before starting the service:"
	elog ""
	elog "  # groupadd --system quasselcore-rs"
	elog "  # useradd --system -g quasselcore-rs -s /sbin/nologin -M quasselcore-rs"
	elog ""
	elog "Configuration: /etc/quasselcore-rs/quasselcore.toml (DB credentials"
	elog "belong in that file, never in the unit). The unit runs the core with"
	elog "--configdir=/etc/quasselcore-rs under ProtectSystem=strict, so /etc"
	elog "is read-only at runtime. The shipped quasselcore.toml therefore"
	elog "selects the SQLite backend and points sqlite_path at the state"
	elog "directory up front (F-75 / D2-04):"
	elog ""
	elog "  backend = \"sqlite\""
	elog "  sqlite_path = \"/var/lib/quasselcore-rs/quassel-storage.sqlite\""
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
	elog "  # runuser -u quasselcore-rs -- /usr/bin/quasselcore-rs \\"
	elog "        --configdir=/etc/quasselcore-rs --add-user"
	elog ""
	elog "Then start the service:"
	elog "  # systemctl enable --now quasselcore-rs.service"
}
