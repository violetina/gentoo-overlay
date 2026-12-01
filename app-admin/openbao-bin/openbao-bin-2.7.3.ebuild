# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit fcaps systemd

DESCRIPTION="Open-source secrets management tool (OpenBao prebuilt release binary)"
HOMEPAGE="https://openbao.org/ https://github.com/openbao/openbao"

SRC_URI="
	amd64? ( https://github.com/openbao/openbao/releases/download/v${PV}/openbao_${PV}_linux_amd64.tar.gz -> ${P}-linux-amd64.tar.gz )
	arm64? ( https://github.com/openbao/openbao/releases/download/v${PV}/openbao_${PV}_linux_arm64.tar.gz -> ${P}-linux-arm64.tar.gz )
"

LICENSE="MPL-2.0"
SLOT="0"
KEYWORDS="amd64 arm64"

S="${WORKDIR}"

RESTRICT="strip mirror"

QA_PREBUILT="usr/bin/bao"

DEPEND="
	acct-group/openbao
	acct-user/openbao
"
RDEPEND="${DEPEND}"

FILECAPS=(
	-m 755 'cap_ipc_lock=+ep' usr/bin/bao
)

src_unpack() {
	local archive
	if use amd64; then
		archive="${P}-linux-amd64.tar.gz"
	elif use arm64; then
		archive="${P}-linux-arm64.tar.gz"
	else
		die "no supported ARCH USE flag enabled for ${P}"
	fi
	unpack "${archive}"
}

src_install() {
	dobin bao

	local d
	for d in LICENSE LICENSE.md README.md; do
		[[ -f ${d} ]] && dodoc "${d}"
	done

	insinto /etc/openbao
	doins "${FILESDIR}/openbao.hcl.example"

	systemd_dounit "${FILESDIR}/openbao.service"

	keepdir /var/lib/openbao/data /var/log/openbao
	fowners openbao:openbao /var/lib/openbao /var/lib/openbao/data /var/log/openbao
	fperms 0750 /var/lib/openbao /var/log/openbao
	fperms 0700 /var/lib/openbao/data
}

pkg_postinst() {
	fcaps_pkg_postinst
	elog "OpenBao installed as /usr/bin/bao."
	elog "Copy /etc/openbao/openbao.hcl.example to /etc/openbao/openbao.hcl"
	elog "(owned by openbao:openbao, mode 0640) before enabling openbao.service."
}
