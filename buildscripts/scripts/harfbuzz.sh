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

unset CC CXX # meson wants these unset

meson setup $build --cross-file "$prefix_dir"/crossfile.txt \
	-Draster=disabled -Dvector=disabled -Dgpu=disabled -Dgpu_demo=disabled \
	-Dsubset=disabled -Dutilities=disabled -Dpng=disabled -Dzlib=disabled \
	-Dauto_features=disabled -Dfreetype=disabled \
	-Dtests=disabled -Ddocs=disabled
ninja -C $build -j$cores
DESTDIR="$prefix_dir" ninja -C $build install
