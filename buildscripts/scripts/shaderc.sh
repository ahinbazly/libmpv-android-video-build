#!/bin/bash -e

. ../../include/depinfo.sh
. ../../include/path.sh

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	rm -rf local include libs
	exit 0
else
	exit 255
fi

builddir=$PWD

abi=armeabi-v7a
[[ "$ndk_triple" == "aarch64"* ]] && abi=arm64-v8a
[[ "$ndk_triple" == "x86_64"* ]] && abi=x86_64
[[ "$ndk_triple" == "i686"* ]] && abi=x86

# build using the NDK's scripts, but keep object files in our build dir
cd "$(dirname "$(which ndk-build)")/sources/third_party/shaderc"
ndk-build -j$cores \
	NDK_PROJECT_PATH=. APP_BUILD_SCRIPT=Android.mk \
	APP_PLATFORM=android-26 APP_STL=c++_static APP_ABI=$abi \
	NDK_APP_OUT="$builddir" NDK_APP_LIBS_OUT="$builddir/libs" \
	libshaderc_combined

cd "$builddir"
mkdir -p "$prefix_dir/include" "$prefix_dir/lib"
cp -r include/* "$prefix_dir/include"
archive="$prefix_dir/lib/libshaderc_combined.a"
cp "libs/c++_static/$abi/libshaderc.a" "$archive"
test -s "$prefix_dir/include/shaderc/shaderc.h"
case "$abi" in
    arm64-v8a) machine=AArch64 ;;
    armeabi-v7a) machine=ARM ;;
    x86) machine='Intel 80386' ;;
    x86_64) machine='Advanced Micro Devices X86-64' ;;
esac
set -o pipefail
llvm-readelf -h "$archive" | awk -v expected="$machine" '
    /Machine:/ { sub(/^.*Machine: +/, ""); if ($0 != expected) exit 1; seen++ }
    END { if (!seen) exit 1 }'

# libplacebo queries shaderc, while the NDK combines the static libraries.
mkdir -p "$prefix_dir"/lib/pkgconfig
cat >"$prefix_dir"/lib/pkgconfig/shaderc_combined.pc <<"END"
Name: shaderc_combined
Description: NDK r30 combined shader compiler
Version: 2022.3
Libs: -L/usr/lib -lshaderc_combined
Cflags: -I/usr/include
END
ln -sf shaderc_combined.pc "$prefix_dir/lib/pkgconfig/shaderc.pc"
pkg-config --atleast-version=2019.1 shaderc
pkg-config --libs --cflags shaderc
