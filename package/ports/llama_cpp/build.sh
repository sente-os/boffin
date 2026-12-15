#!/bin/bash
NAME=llama_cpp VERSION=1.1.1 REVISION=3
SUMMARY="llama.cpp's libraries, to build the Boffin Kit with"
DESCRIPTION="libllama and libggml, which run language models in the GGUF \
format on the processor, as static libraries and their headers: the Boffin \
Kit is linked with them, and needs nothing of this package to run."
LICENSE="MIT" COPYRIGHT="2023-2026 The ggml authors"
HOMEPAGE="https://github.com/ggml-org/llama.cpp"
. "$(dirname "$0")/../lib.sh"

# The libraries alone, static, so that the Boffin Kit carries them inside its
# own program. Plain ARMv8.0 on arm64, as the Pi 4 runs, never this machine's
# processor; its own threads, not OpenMP.
ARM=()
[ "$ARCH" = arm64 ] && ARM=(-DGGML_CPU_ARM_ARCH=armv8-a)
cmake -B build -S . -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF \
	-DGGML_NATIVE=OFF "${ARM[@]}" -DGGML_OPENMP=OFF \
	-DLLAMA_BUILD_COMMON=OFF -DLLAMA_BUILD_TESTS=OFF -DLLAMA_BUILD_TOOLS=OFF \
	-DLLAMA_BUILD_EXAMPLES=OFF -DLLAMA_BUILD_SERVER=OFF -DLLAMA_BUILD_APP=OFF \
	-DLLAMA_OPENSSL=OFF -DLLAMA_BUILD_IS_DEV=OFF -Wno-dev \
	> "$WORK/configure.log" 2>&1
make -C build -j"$JOBS" llama > "$WORK/build.log" 2>&1

# In their own folder of develop/, as nothing but the Boffin Kit is to link
# them.
DEVELOP=$STAGE$PREFIX/develop
mkdir -p "$DEVELOP/lib/llama_cpp" "$DEVELOP/headers/llama_cpp"
find build -name 'lib*.a' -exec cp {} "$DEVELOP/lib/llama_cpp/" \;
cp include/llama.h ggml/include/*.h "$DEVELOP/headers/llama_cpp/"
ls "$DEVELOP/lib/llama_cpp"

create_package
