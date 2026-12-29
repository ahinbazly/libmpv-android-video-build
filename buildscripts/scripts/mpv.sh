#!/bin/bash -e

. ../../include/depinfo.sh
. ../../include/path.sh

build=_build$ndk_suffix

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	rm -rf _build$ndk_suffix
	exit 0
else
	exit 255
fi

unset CC CXX # meson wants these unset

# Check the per-ABI static closure before configuring the shared consumer.
pkg-config --static --libs libavfilter libavformat libass libplacebo
pkg-config --atleast-version=1.4.309 vulkan

meson setup $build --cross-file "$prefix_dir"/crossfile.txt \
	--strip \
	--prefer-static -Db_lundef=true \
	--default-library shared \
	-Dgpl=false \
	-Dlibmpv=true \
	-Dbuild-date=false \
	-Dlua=disabled -Dlibcurl=disabled -Duchardet=disabled \
	-Dcplayer=false \
	-Diconv=disabled \
	-Dvulkan=enabled -Dgl=enabled -Degl-android=enabled \
	-Dandroid-media-ndk=enabled -Dlcms2=enabled \
	-Dmanpage-build=disabled

ninja -C $build -j$cores
DESTDIR="$prefix_dir" ninja -C $build install

llvm-readelf -d "$prefix_dir/lib/libmpv.so" >"$build/dynamic.txt"
if grep -F 'libc++_shared.so' "$build/dynamic.txt"; then
    echo 'Unexpected shared C++ runtime' >&2
    exit 1
fi
ln -sf "$prefix_dir"/lib/libmpv.so "$native_dir"
