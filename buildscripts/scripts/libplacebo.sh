#!/bin/bash -e

. ../../include/depinfo.sh
. ../../include/path.sh

build=_build$ndk_suffix

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	rm -rf $build
	exit 0
else
	exit 255
fi

# Use the same locked headers for libplacebo and mpv. Link the NDK loader.
headers=3rdparty/Vulkan-Headers/include
grep -Eq '^#define VK_HEADER_VERSION +345$' "$headers/vulkan/vulkan_core.h"
mkdir -p "$prefix_dir/include" "$prefix_dir/lib/pkgconfig"
cp -R "$headers/vulkan" "$headers/vk_video" "$prefix_dir/include/"
cat >"$prefix_dir/lib/pkgconfig/vulkan.pc" <<'PC'
Name: Vulkan
Description: Locked Vulkan-Headers with the Android system loader
Version: 1.4.345
Libs: -lvulkan
Cflags: -I/usr/include
PC
pkg-config --atleast-version=2019.1 shaderc
unset CC CXX
meson setup $build --cross-file "$prefix_dir"/crossfile.txt \
	-Ddefault_library=static -Dvulkan=enabled -Dopengl=enabled \
	-Dshaderc=enabled -Dglslang=disabled -Dlcms=enabled -Ddovi=enabled -Dlibdovi=disabled \
	-Ddemos=false -Dtests=false -Dbench=false -Dfuzz=false

ninja -C $build -j$cores
DESTDIR="$prefix_dir" ninja -C $build install

# add missing library for static linking
# this isn't "-lstdc++" due to a meson bug: https://github.com/mesonbuild/meson/issues/11300
${SED:-sed} '/^Libs:/ s|$| -lc++|' "$prefix_dir/lib/pkgconfig/libplacebo.pc" -i
