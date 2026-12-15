# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit systemd

DESCRIPTION="Desktop Session / AI Worker boot modes for systemd-boot (targets, kernel-install hook, helpers)"
HOMEPAGE="https://gitea.homelab.pet/tetja/infra"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"
IUSE="kde"

RDEPEND="
	sys-apps/systemd[boot]
	sys-apps/util-linux
	sys-boot/efibootmgr
	kde? ( kde-apps/kdialog )
"

src_install() {
	# kernel-install plugin: splits the entry of every new kernel into the two modes
	exeinto /usr/lib/kernel/install.d
	doexe "${FILESDIR}"/91-boot-modes.install

	exeinto /usr/libexec/${PN}
	doexe "${FILESDIR}"/make-entries

	dosbin "${FILESDIR}"/boot-mode "${FILESDIR}"/boot-repair

	systemd_dounit "${FILESDIR}"/desktop.target "${FILESDIR}"/ai-worker.target

	if use kde; then
		dobin "${FILESDIR}"/boot-menu
		insinto /usr/share/applications
		doins "${FILESDIR}"/boot-menu.desktop
	fi

	# For Windows: puts systemd-boot back in front after a Windows or firmware update.
	insinto /usr/share/${PN}
	doins "${FILESDIR}"/restore-systemd-boot.ps1
}

pkg_postinst() {
	elog "Run 'boot-mode regen' once to split the existing kernel entries into Desktop Session and AI Worker."
	elog "boot-mode desktop|ai      persistent mode (also reboots), boot-repair restores the firmware entries from Linux."
	elog "From Windows: /usr/share/${PN}/restore-systemd-boot.ps1 (copy it to the ESP, run as administrator)."
}
