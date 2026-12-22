EAPI=8

PYTHON_COMPAT=( python3_12 python3_13 python3_14 )
DISTUTILS_SINGLE_IMPL=1
DISTUTILS_USE_PEP517=setuptools

inherit desktop distutils-r1 systemd xdg-utils

MY_PV="1.0.8"

# The web dashboard and the TUI are pnpm workspaces built with vite and
# esbuild. There is no vendored node_modules tarball, so building them means
# running `pnpm install` against the registry from src_compile -- hence the
# network-sandbox restriction below. Turn both flags off for a fully sandboxed
# build of just the Python side.
#
# In v0.23.x upstream migrated from npm workspaces to pnpm 12 (pinned in
# pm/lock.json to 12.15.0, enforced by scripts/build/node-deps.mjs). Fetch the
# pinned @pnpm/exe native binary and companion pnpm dist (bundled node-gyp)
# matching pm/lock.json.
PNPM_PV="12.15.0"
PNPM_DIST_TARBALL="pnpm-${PNPM_PV}.tgz"
PNPM_EXE_X64_TARBALL="exe.linux-x64-${PNPM_PV}.tgz"
PNPM_EXE_ARM64_TARBALL="exe.linux-arm64-${PNPM_PV}.tgz"

DESCRIPTION="Self-improving Hermes AI agent"
HOMEPAGE="https://github.com/NousResearch/hermes-agent"
SRC_URI="
	https://github.com/NousResearch/${PN}/archive/refs/tags/v${MY_PV}.tar.gz
		-> ${PN}-${PV}.tar.gz
	web? (
		https://registry.npmjs.org/pnpm/-/${PNPM_DIST_TARBALL}
		amd64? ( https://registry.npmjs.org/@pnpm/exe.linux-x64/-/${PNPM_EXE_X64_TARBALL} )
		arm64? ( https://registry.npmjs.org/@pnpm/exe.linux-arm64/-/${PNPM_EXE_ARM64_TARBALL} )
	)
	tui? (
		https://registry.npmjs.org/pnpm/-/${PNPM_DIST_TARBALL}
		amd64? ( https://registry.npmjs.org/@pnpm/exe.linux-x64/-/${PNPM_EXE_X64_TARBALL} )
		arm64? ( https://registry.npmjs.org/@pnpm/exe.linux-arm64/-/${PNPM_EXE_ARM64_TARBALL} )
	)
"

LICENSE="MIT"
SLOT="0"
# Masked until verified (see git log): a plain `emerge -u @world` must not pull 1.0.x in unreviewed.
KEYWORDS=""
IUSE="+azure +desktop +firecrawl +mcp +otlp +stt +tts +tui +web"
REQUIRED_USE="desktop? ( web )"

RESTRICT="
	web? ( network-sandbox )
	tui? ( network-sandbox )
"

# Upstream exact-pins every dependency (==X.Y.Z) as a PyPI supply-chain
# measure; see the rationale in pyproject.toml. Those pins are deliberately
# not reproduced here -- the tree is the trusted source of versions, and
# several pins are already behind it. Only upstream's security-motivated
# floors are kept.
RDEPEND="$(python_gen_cond_dep '
	dev-python/aiohttp[${PYTHON_USEDEP}]
	dev-python/anthropic[${PYTHON_USEDEP}]
	dev-python/certifi[${PYTHON_USEDEP}]
	dev-python/croniter[${PYTHON_USEDEP}]
	>=dev-python/cryptography-50.0.0[${PYTHON_USEDEP}]
	dev-python/defusedxml[${PYTHON_USEDEP}]
	dev-python/fastapi[${PYTHON_USEDEP}]
	dev-python/fire[${PYTHON_USEDEP}]
	dev-python/httpx[${PYTHON_USEDEP}]
	dev-python/jinja2[${PYTHON_USEDEP}]
	dev-python/markdown[${PYTHON_USEDEP}]
	dev-python/openai[${PYTHON_USEDEP}]
	dev-python/packaging[${PYTHON_USEDEP}]
	dev-python/pathspec[${PYTHON_USEDEP}]
	dev-python/pillow[${PYTHON_USEDEP}]
	dev-python/prompt-toolkit[${PYTHON_USEDEP}]
	dev-python/psutil[${PYTHON_USEDEP}]
	dev-python/ptyprocess[${PYTHON_USEDEP}]
	dev-python/pydantic[${PYTHON_USEDEP}]
	dev-python/pyjwt[${PYTHON_USEDEP}]
	dev-python/python-dotenv[${PYTHON_USEDEP}]
	dev-python/python-multipart[${PYTHON_USEDEP}]
	dev-python/qrcode[${PYTHON_USEDEP}]
	dev-python/pyyaml[${PYTHON_USEDEP}]
	dev-python/requests[${PYTHON_USEDEP}]
	dev-python/rich[${PYTHON_USEDEP}]
	dev-python/ruamel-yaml[${PYTHON_USEDEP}]
	dev-python/snowballstemmer[${PYTHON_USEDEP}]
	dev-python/socksio[${PYTHON_USEDEP}]
	dev-python/tenacity[${PYTHON_USEDEP}]
	dev-python/tomli-w[${PYTHON_USEDEP}]
	dev-python/truststore[${PYTHON_USEDEP}]
	>=dev-python/urllib3-2.7.0[${PYTHON_USEDEP}]
	dev-python/uvicorn[${PYTHON_USEDEP}]
	dev-python/websockets[${PYTHON_USEDEP}]
')"
# The TUI bundle is a single self-contained entry.js, but it is still run as
# `node .../dist/entry.js` at runtime. The web dashboard is static assets
# served by uvicorn, so it needs no Node once built.
RDEPEND+="
	tui? ( >=net-libs/nodejs-26.0.0 )
"
# mcp: upstream pins mcp==2.3.0; 1.x lacks max_sse_event_size in
# streamable_http_client, so the MCP client fails to connect.
RDEPEND+="$(python_gen_cond_dep '
	azure? (
		dev-python/azure-identity[${PYTHON_USEDEP}]
	)
	firecrawl? (
		dev-python/firecrawl-py[${PYTHON_USEDEP}]
	)
	mcp? (
		>=dev-python/mcp-2.3.0[${PYTHON_USEDEP}]
	)
	otlp? (
		dev-python/opentelemetry-exporter-otlp-proto-http[${PYTHON_USEDEP}]
		dev-python/opentelemetry-sdk[${PYTHON_USEDEP}]
	)
	stt? (
		dev-python/numpy[${PYTHON_USEDEP}]
		dev-python/sounddevice[numpy,${PYTHON_USEDEP}]
		dev-python/faster-whisper[${PYTHON_USEDEP}]
	)
')"
RDEPEND+="
	tts? ( media-video/ffmpeg[lame] )
"
# The desktop launcher opens the dashboard as a Chromium-family --app window;
# a normal browser tab keeps Ctrl+T/N/W for itself, the app window hands them
# to the chat terminal.
RDEPEND+="
	desktop? (
		net-misc/curl
		|| (
			www-client/google-chrome
			www-client/google-chrome-beta
			www-client/google-chrome-unstable
			www-client/microsoft-edge
		)
	)
"
BDEPEND="
	web? ( >=net-libs/nodejs-26.0.0 )
	tui? ( >=net-libs/nodejs-26.0.0 )
"
# Upstream's app icon is a single 1024px PNG; hicolor has no 1024x1024
# directory, so it is scaled to the sizes the theme actually indexes.
BDEPEND+="
	desktop? ( $(python_gen_cond_dep 'dev-python/pillow[${PYTHON_USEDEP}]') )
"

S="${WORKDIR}/${PN}-${MY_PV}"

PATCHES=(
	# anthropic>=2 is built on httpx2 and rejects httpx.Timeout/Client with a TypeError;
	# build the SDK timeout from the package the installed SDK actually uses.
	"${FILESDIR}"/${P}-anthropic-sdk-httpx2.patch
)

PNPM_DIR="${WORKDIR}/pnpm-bin"

src_unpack() {
	unpack "${PN}-${PV}.tar.gz"

	if use web || use tui; then
		local exe_tarball="${PNPM_EXE_X64_TARBALL}"
		use arm64 && exe_tarball="${PNPM_EXE_ARM64_TARBALL}"

		mkdir -p "${PNPM_DIR}" || die
		tar -xzf "${DISTDIR}/${exe_tarball}" -C "${PNPM_DIR}" \
			--strip-components=1 || die "failed to unpack ${exe_tarball}"
		mkdir -p "${WORKDIR}/pnpm-pkg" || die
		tar -xzf "${DISTDIR}/${PNPM_DIST_TARBALL}" -C "${WORKDIR}/pnpm-pkg" \
			--strip-components=1 || die "failed to unpack ${PNPM_DIST_TARBALL}"
		mv "${WORKDIR}/pnpm-pkg/dist" "${PNPM_DIR}/dist" || die
		chmod +x "${PNPM_DIR}/pnpm" || die
	fi
}

src_prepare() {
	# Widen requires-python if upstream tightens the lower bound.
	sed -i -e 's/^requires-python = ">=3\.11,<3\.15"$/requires-python = ">=3.12,<3.15"/' \
		pyproject.toml || die
	grep -q 'requires-python = ">=3.12,<3.15"' pyproject.toml ||
		die "requires-python patch did not apply"

	# Drop uv's exclude-newer/exclude-newer-package cutoffs; version selection
	# is the package manager's job here.
	sed -i '/^exclude-newer/d' pyproject.toml || die "failed to relax uv exclude-newer"

	distutils-r1_src_prepare
}

python_compile() {
	local -x HERMES_NIX_BUILD=1
	distutils-r1_python_compile
}

src_compile() {
	distutils-r1_src_compile

	use web || use tui || return 0

	# pnpm insists on a writable HOME, cache, and store; keep all inside ${T}
	# so nothing lands in the builder's real home.
	local -x HOME="${T}/pnpm-home"
	local -x XDG_CACHE_HOME="${T}/pnpm-cache"
	local -x XDG_DATA_HOME="${T}/pnpm-data"
	local -x XDG_STATE_HOME="${T}/pnpm-state"
	local -x PATH="${PNPM_DIR}:${PATH}"
	mkdir -p "${HOME}" "${XDG_CACHE_HOME}" "${XDG_DATA_HOME}" "${XDG_STATE_HOME}" || die

	local ws_args=()
	use web && ws_args+=( --workspace web )
	use tui && ws_args+=( --workspace ui-tui )

	einfo "Installing node workspace dependencies (pnpm, needs network)"
	CI=true node scripts/build/node-deps.mjs --source "${S}" "${ws_args[@]}" ||
		die "pnpm workspace dependency install failed"

	if use web; then
		einfo "Building the web dashboard"
		node scripts/build/web.mjs --source "${S}" --icons "${S}" \
			--out "${WORKDIR}/web_dist" || die "web build failed"
	fi

	if use tui; then
		einfo "Building the TUI bundle"
		node scripts/build/tui.mjs --source "${S}" \
			--out "${WORKDIR}/tui_product" || die "TUI esbuild failed"

		mkdir -p "${WORKDIR}/tui_dist" || die
		cp -r "${WORKDIR}/tui_product/dist/." "${WORKDIR}/tui_dist/" || die
		cp "${WORKDIR}/tui_product/package.json" "${WORKDIR}/tui_dist/" || die

		# entry.js resolves its Python helpers (gateway_bootstrap.py,
		# clipboard_image.py) from tui_dist/scripts first. The helpers locate
		# the Python source root as parents[2] (source tree layout); from
		# hermes_cli/tui_dist/scripts/ that is hermes_cli/, so use parents[3]
		# (site-packages).
		sed -i 's/\.resolve()\.parents\[2\]/.resolve().parents[3]/' \
			"${WORKDIR}/tui_dist/scripts/"*.py || die
		grep -q 'parents\[3\]' "${WORKDIR}/tui_dist/scripts/gateway_bootstrap.py" ||
			die "helper parents[] patch did not apply"
	fi
}

python_install() {
	distutils-r1_python_install

	local sitedir
	sitedir=$(python_get_sitedir) || die

	if use web; then
		insinto "${sitedir}/hermes_cli"
		doins -r "${WORKDIR}/web_dist"
	fi

	if use tui; then
		insinto "${sitedir}/hermes_cli"
		doins -r "${WORKDIR}/tui_dist"
	fi
}

python_install_all() {
	distutils-r1_python_install_all

	insinto /usr/share/hermes-agent
	doins -r locales skills optional-skills optional-mcps

	local envd="${T}/99hermes-agent"
	cat > "${envd}" <<-EOF || die
		HERMES_BUNDLED_LOCALES="${EPREFIX}/usr/share/hermes-agent/locales"
		HERMES_BUNDLED_SKILLS="${EPREFIX}/usr/share/hermes-agent/skills"
		HERMES_OPTIONAL_SKILLS="${EPREFIX}/usr/share/hermes-agent/optional-skills"
		HERMES_OPTIONAL_MCPS="${EPREFIX}/usr/share/hermes-agent/optional-mcps"
	EOF

	if use web; then
		local sitedir
		sitedir=$(python_get_sitedir) || die
		echo "HERMES_WEB_DIST=\"${sitedir#"${D}"}/hermes_cli/web_dist\"" \
			>> "${envd}" || die
	fi

	if use tui; then
		echo "HERMES_NODE=\"${EPREFIX}/usr/bin/node\"" >> "${envd}" || die
	fi

	doenvd "${envd}"

	if use web; then
		systemd_douserunit "${FILESDIR}"/hermes-dashboard.service
	fi

	if use desktop; then
		dobin "${FILESDIR}"/hermes-dashboard-app
		domenu "${FILESDIR}"/hermes-dashboard.desktop
		local size
		for size in 16 22 24 32 48 64 128 256 512; do
			"${EPYTHON}" - "${size}" <<-EOF || die "icon resize to ${size} failed"
				import sys
				from PIL import Image
				n = int(sys.argv[1])
				Image.open("apps/desktop/assets/icon.png").resize(
				    (n, n), Image.LANCZOS).save("${T}/hermes-dashboard-%d.png" % n)
			EOF
			newicon -s "${size}" "${T}/hermes-dashboard-${size}.png" hermes-dashboard.png
		done
	fi

	dodoc README.md SECURITY.md
}

pkg_postinst() {
	if use desktop; then
		xdg_desktop_database_update
		xdg_icon_cache_update
	fi

	if ! use web || ! use tui; then
		ewarn "Built without:$(usev !web ' web')$(usev !tui ' tui'). Both need"
		ewarn "'pnpm install' against the npm registry during src_compile, which is"
		ewarn "why they carry RESTRICT=network-sandbox. Enable the flags to"
		ewarn "build them."
	fi

	if ! use tts; then
		ewarn "Built without tts: media-video/ffmpeg[lame] is not enforced."
		ewarn "Hermes' TTS delivery path shells out to ffmpeg for MP3 encoding"
		ewarn "and will fail at runtime (not merge time) with \"Default encoder"
		ewarn "for format mp3 (codec mp3) is probably disabled\" unless ffmpeg"
		ewarn "already has USE=lame from elsewhere."
	fi

	elog "Bundled locales, skills, optional-skills and optional-mcps are"
	elog "installed under ${EROOT}/usr/share/hermes-agent and wired up via"
	elog "/etc/env.d/99hermes-agent. Run 'env-update && source /etc/profile'"
	elog "or start a new login shell before first use."
	elog ""
	elog "Those env vars take precedence over a source checkout's own asset"
	elog "trees. If you also develop against a hermes-agent git clone, unset"
	elog "HERMES_BUNDLED_* and HERMES_OPTIONAL_* in that shell."
	elog ""
	if use web || use tui; then
		elog "The$(usev web ' web dashboard')$(usev tui ' TUI') needs no"
		elog "environment: it is installed inside the Python package tree, so"
		elog "'hermes dashboard' works from any shell. Pass --skip-build to"
		elog "the dashboard so it serves that build instead of trying to run"
		elog "'pnpm run build' against a web/ checkout that is not installed."
		elog ""
	fi
	if use web; then
		elog "A systemd user unit serves the dashboard on 127.0.0.1:9119:"
		elog "  systemctl --user enable --now hermes-dashboard.service"
		elog "A ~/.config/systemd/user/hermes-dashboard.service of your own"
		elog "overrides it; remove that file to use the packaged unit."
		elog ""
	fi
	if use desktop; then
		elog "'Hermes Dashboard' in the application menu (hermes-dashboard-app)"
		elog "opens http://127.0.0.1:9119/chat as a Chrome --app window, where"
		elog "Ctrl+T/N/W reach the chat instead of opening tabs. If the dashboard"
		elog "is not answering it starts the hermes-dashboard user unit first."
		elog ""
	fi
	elog "Hermes Agent expects many optional providers and skills." \
		"Ensure the corresponding Python packages are installed."
}

pkg_postrm() {
	xdg_desktop_database_update
	xdg_icon_cache_update
}
