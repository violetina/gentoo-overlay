# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DISTUTILS_USE_PEP517=hatchling
PYPI_VERIFY_REPO=https://github.com/modelcontextprotocol/python-sdk
PYTHON_COMPAT=( python3_{13..14} )

inherit distutils-r1 optfeature pypi

DESCRIPTION="Model Context Protocol SDK"
HOMEPAGE="
	https://modelcontextprotocol.io/
	https://github.com/modelcontextprotocol/python-sdk
	https://pypi.org/project/mcp/
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

# 2.x moved httpx -> httpx2 (SSE parsing is built in, no httpx-sse), split the
# wire types into dev-python/mcp-types (exact version pin) and made the CLI
# (typer, python-dotenv) optional; pydantic-settings and websockets are no
# longer used.
# >=cryptography-3.4.0 via pyjwt[crypto] (>=pyjwt-2.10.1)
RDEPEND="
	>=dev-python/anyio-4.10[${PYTHON_USEDEP}]
	>=dev-python/cryptography-3.4.0[${PYTHON_USEDEP}]
	>=dev-python/httpx2-2.10.0[${PYTHON_USEDEP}]
	>=dev-python/jsonschema-4.20.0[${PYTHON_USEDEP}]
	~dev-python/mcp-types-${PV}[${PYTHON_USEDEP}]
	>=dev-python/opentelemetry-api-1.28.0[${PYTHON_USEDEP}]
	>=dev-python/pydantic-2.12.0[${PYTHON_USEDEP}]
	>=dev-python/pyjwt-2.10.1[${PYTHON_USEDEP}]
	>=dev-python/python-multipart-0.0.9[${PYTHON_USEDEP}]
	>=dev-python/sse-starlette-3.0.0[${PYTHON_USEDEP}]
	>=dev-python/starlette-0.48.0[${PYTHON_USEDEP}]
	>=dev-python/typing-extensions-4.13.0[${PYTHON_USEDEP}]
	>=dev-python/typing-inspection-0.4.1[${PYTHON_USEDEP}]
	>=dev-python/uvicorn-0.31.1[${PYTHON_USEDEP}]
"
BDEPEND="
	dev-python/uv-dynamic-versioning[${PYTHON_USEDEP}]
	test? (
		>=dev-python/blockbuster-1.5.27[${PYTHON_USEDEP}]
		dev-python/coverage[${PYTHON_USEDEP}]
		>=dev-python/dirty-equals-0.9.0[${PYTHON_USEDEP}]
		>=dev-python/opentelemetry-sdk-1.39.1[${PYTHON_USEDEP}]
		>=dev-python/python-dotenv-1.0.0[${PYTHON_USEDEP}]
		>=dev-python/trio-0.26.2[${PYTHON_USEDEP}]
		>=dev-python/typer-0.16.0[${PYTHON_USEDEP}]
	)
"

EPYTEST_PLUGINS=( anyio inline-snapshot )
EPYTEST_XDIST=1
distutils_enable_tests pytest

src_prepare() {
	distutils-r1_src_prepare

	# The suite captures spans through dev-python/logfire (not packaged).
	# Drop the logfire-backed fixtures; the span tests are ignored below.
	sed -i -e '/^from logfire/d' -e '/^@pytest.fixture(name="capfire")/,$d' \
		tests/conftest.py || die
	rm tests/server/conftest.py || die
}

python_compile() {
	# uv-dynamic-versioning reads the version from git, absent in the sdist.
	local -x UV_DYNAMIC_VERSIONING_BYPASS=${PV}
	distutils-r1_python_compile
}

python_test() {
	local EPYTEST_IGNORE=(
		# Require dev-python/logfire (span capture)
		tests/docs_src/test_opentelemetry.py
		tests/server/test_otel.py
		tests/shared/test_otel.py
		# Requires dev-python/pytest-examples which depends on missing Python
		# bindings in dev-util/ruff::gentoo
		tests/test_examples.py
		# Docs site tooling (zensical, translation pipeline)
		tests/docs/test_build_config.py
		tests/docs/test_translations.py
	)

	# The example-story suite imports the unpublished in-tree 'stories' package
	local -x PYTHONPATH="${S}/examples${PYTHONPATH:+:${PYTHONPATH}}"
	epytest
}

pkg_postinst() {
	optfeature "the 'mcp' CLI" "dev-python/typer dev-python/python-dotenv"
	optfeature "colorized log output" dev-python/rich
}
