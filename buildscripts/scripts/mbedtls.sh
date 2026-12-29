#!/bin/bash -e

. ../../include/depinfo.sh
. ../../include/path.sh

if [ "$1" == "build" ]; then
	true
elif [ "$1" == "clean" ]; then
	make clean
	exit 0
else
	exit 255
fi

# The Makefile shares objects across ABIs. Install only headers and archives.
make clean
make -j"$cores" CFLAGS="-O2 -fPIC" lib
mkdir -p "$prefix_dir/include" "$prefix_dir/lib"
cp -R include/mbedtls include/psa "$prefix_dir/include/"
cp library/libmbed{tls,x509,crypto}.a "$prefix_dir/lib/"
