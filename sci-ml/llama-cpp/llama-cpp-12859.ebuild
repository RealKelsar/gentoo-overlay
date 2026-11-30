# Copyright 2026 tetja
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake cuda flag-o-matic toolchain-funcs

# The version is the upstream build number: PV=12859 -> tag b12859.
MY_TAG="b${PV}"

DESCRIPTION="LLM inference in C/C++ (llama-server, llama-cli), tracked by build tag"
HOMEPAGE="https://github.com/ggml-org/llama.cpp"
SRC_URI="
	https://github.com/ggml-org/llama.cpp/archive/refs/tags/${MY_TAG}.tar.gz -> ${P}.tar.gz
	https://github.com/ggml-org/llama.cpp/releases/download/${MY_TAG}/llama-${MY_TAG}-ui.tar.gz -> ${P}-ui.tar.gz
"
S="${WORKDIR}/llama.cpp-${MY_TAG}"

LICENSE="MIT"
SLOT="0"
KEYWORDS="~amd64"

X86_CPU_FLAGS=(
	amx_bf16 amx_int8 amx_tile avx avx2 avx512_bf16 avx512_vnni avx512f
	avx512vbmi avx_vnni bmi2 f16c fma3 sse4_2
)
CPU_FLAGS=( "${X86_CPU_FLAGS[@]/#/cpu_flags_x86_}" )

IUSE="${CPU_FLAGS[*]} cuda openmp openssl vulkan"

RDEPEND="
	cuda? ( dev-util/nvidia-cuda-toolkit:= )
	openssl? ( dev-libs/openssl:= )
	vulkan? ( media-libs/vulkan-loader )
"
DEPEND="
	${RDEPEND}
	vulkan? (
		dev-util/spirv-headers
		dev-util/vulkan-headers
	)
"
BDEPEND="
	vulkan? ( media-libs/shaderc )
"

pkg_setup() {
	[[ ${MERGE_TYPE} != binary ]] && use openmp && tc-check-openmp
}

src_prepare() {
	use cuda && cuda_src_prepare
	cmake_src_prepare

	# The web UI is a separate release asset that the server embeds.
	mkdir -p "${S}"/tools/ui || die
	cp -a "${WORKDIR}"/llama-${MY_TAG}-ui "${S}"/tools/ui/dist || die
}

src_configure() {
	local mycmakeargs=(
		-DLLAMA_BUILD_IS_DEV=OFF
		-DLLAMA_BUILD_TESTS=OFF
		-DLLAMA_BUILD_EXAMPLES=OFF
		-DLLAMA_BUILD_SERVER=ON
		-DLLAMA_TESTS_INSTALL=OFF
		-DBUILD_NUMBER="${PV}"
		-DLLAMA_OPENSSL=$(usex openssl)

		# keep clear of sci-ml/ggml
		-DCMAKE_INSTALL_INCLUDEDIR="include/llama.cpp"
		-DCMAKE_INSTALL_LIBDIR="$(get_libdir)/llama.cpp"
		-DCMAKE_INSTALL_RPATH="\$ORIGIN/../$(get_libdir)/llama.cpp;\$ORIGIN"

		-DGGML_NATIVE=OFF
		-DGGML_CCACHE=OFF
		-DGGML_LTO="$(tc-is-lto)"
		-DGGML_RPC=ON
		-DGGML_OPENMP=$(usex openmp)
		-DGGML_CUDA=$(usex cuda)
		-DGGML_VULKAN=$(usex vulkan)

		-DGGML_SSE42=$(usex cpu_flags_x86_sse4_2)
		-DGGML_AVX=$(usex cpu_flags_x86_avx)
		-DGGML_AVX_VNNI=$(usex cpu_flags_x86_avx_vnni)
		-DGGML_AVX2=$(usex cpu_flags_x86_avx2)
		-DGGML_BMI2=$(usex cpu_flags_x86_bmi2)
		-DGGML_AVX512=$(usex cpu_flags_x86_avx512f)
		-DGGML_AVX512_VBMI=$(usex cpu_flags_x86_avx512vbmi)
		-DGGML_AVX512_VNNI=$(usex cpu_flags_x86_avx512_vnni)
		-DGGML_AVX512_BF16=$(usex cpu_flags_x86_avx512_bf16)
		-DGGML_FMA=$(usex cpu_flags_x86_fma3)
		-DGGML_F16C=$(usex cpu_flags_x86_f16c)
		-DGGML_AMX_TILE=$(usex cpu_flags_x86_amx_tile)
		-DGGML_AMX_INT8=$(usex cpu_flags_x86_amx_int8)
		-DGGML_AMX_BF16=$(usex cpu_flags_x86_amx_bf16)
	)

	if use cuda; then
		local -x CUDAHOSTCXX="$(cuda_gccdir)"
		# tries to recreate dev symlinks
		cuda_add_sandbox
		addpredict "/dev/char/"
	fi

	cmake_src_configure
}

src_install() {
	cmake_src_install
	dodoc CONTRIBUTING.md SECURITY.md
}
