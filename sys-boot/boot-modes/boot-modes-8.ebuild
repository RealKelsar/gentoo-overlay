# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit systemd

DESCRIPTION="Desktop Session / AI Worker boot modes as UKI profiles for systemd-boot (targets, kernel-install hook, helpers)"
HOMEPAGE="https://gitea.homelab.pet/tetja/infra"
S="${WORKDIR}"

LICENSE="GPL-2"
SLOT="0"
KEYWORDS="~amd64"
IUSE="kde"

RDEPEND="
	sys-apps/systemd[boot,ukify,tpm]
	sys-kernel/installkernel[uki,ukify]
	sys-devel/binutils
	sys-apps/util-linux
	sys-boot/efibootmgr
	app-crypt/tpm2-tools
	dev-lang/python
	kde? (
		dev-python/pyqt6[gui,widgets]
		kde-apps/kdialog
	)
"

src_install() {
	# kernel-install plugin: joins the AI Worker profile into the UKI that installkernel (60-ukify) built
	exeinto /usr/lib/kernel/install.d
	doexe "${FILESDIR}"/61-boot-modes-profiles.install "${FILESDIR}"/95-boot-modes-default.install

	dosbin "${FILESDIR}"/boot-mode "${FILESDIR}"/boot-repair "${FILESDIR}"/boot-mode-switch "${FILESDIR}"/boot-guard

	systemd_dounit "${FILESDIR}"/desktop.target "${FILESDIR}"/ai-worker.target "${FILESDIR}"/boot-guard.service
	# SDDM waits for the integrity check (Wants=, so a failing check does not block it)
	insinto "$(systemd_get_systemunitdir)"/sddm.service.d
	newins "${FILESDIR}"/sddm-boot-guard.conf boot-guard.conf
	# template unit: the "@" cannot be part of a name in files/ (Manifest)
	systemd_newunit "${FILESDIR}"/boot-mode-switch.service boot-mode-switch@.service

	if use kde; then
		dobin "${FILESDIR}"/boot-menu
		exeinto /usr/libexec/${PN}
		doexe "${FILESDIR}"/boot-menu-pick
		dobin "${FILESDIR}"/boot-guard-notify
		insinto /etc/xdg/autostart
		doins "${FILESDIR}"/boot-guard-notify.desktop
		insinto /usr/share/applications
		doins "${FILESDIR}"/boot-menu.desktop
	fi

	# For Windows: puts systemd-boot back in front after a Windows or firmware update.
	insinto /usr/share/${PN}
	doins "${FILESDIR}"/restore-systemd-boot.ps1 "${FILESDIR}"/desktop.profile "${FILESDIR}"/ai.profile
}

pkg_postinst() {
	elog "Needs /etc/kernel/uki.conf with Profile=@/usr/share/${PN}/desktop.profile and Cmdline=@/etc/kernel/cmdline."
	elog "boot-menu (USE kde) and its mode switch need a polkit rule that lets the user start boot-mode-switch@*.service (Ansible role boot_modes)."
	elog "A new kernel then gets one UKI with two profiles (entries <uki>@desktop and <uki>@ai)."
	elog "boot-mode desktop|ai      persistent mode (also reboots), boot-repair restores the firmware entries from Linux."
	elog "boot-guard: after the first install run 'boot-guard seal' (seals a secret to the Secure Boot state, PCR 7), then"
	elog "'boot-guard theme' and enable boot-guard.service (Ansible role boot_modes, boot_modes_guard)."
	elog "From Windows: /usr/share/${PN}/restore-systemd-boot.ps1 (copy it to the ESP, run as administrator)."
}
