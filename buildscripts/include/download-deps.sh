#!/bin/bash
set -eo pipefail
cd "$(dirname "$0")/.."
. ./include/depinfo.sh
mkdir -p deps
cd deps

checkout() {
    local dir=$1 repo=$2 commit=$3 ref=${4:-$3}
    if [[ ! -d $dir/.git && ! -f $dir/.git ]]; then
        git init -q "$dir"
        git -C "$dir" remote add origin "https://github.com/$repo.git"
    fi
    if [[ $ref == refs/tags/* ]]; then
        git -C "$dir" fetch --depth=1 origin "$ref:$ref"
        [[ $(git -C "$dir" rev-parse "$ref^{commit}") == "$commit" ]] || {
            echo "Unexpected tag target for $dir $ref" >&2
            exit 1
        }
    elif ! git -C "$dir" cat-file -e "$commit^{commit}" 2>/dev/null; then
        git -C "$dir" fetch --depth=1 origin "$ref"
        [[ $(git -C "$dir" rev-parse 'FETCH_HEAD^{commit}') == "$commit" ]] || exit 1
    fi
    if ! git -C "$dir" rev-parse --verify HEAD >/dev/null 2>&1; then
        git -C "$dir" checkout -q --detach "$commit"
    fi
    [[ $(git -C "$dir" rev-parse HEAD) == "$commit" ]] || { echo "Wrong revision in $dir" >&2; exit 1; }
    git -C "$dir" diff --quiet --ignore-submodules HEAD --
    echo "Verified $dir $commit"
}

for pkg in "${sources[@]}"; do
    repo=repo_$pkg tag=v_$pkg sha=sha_$pkg
    checkout "$pkg" "${!repo}" "${!sha}" "refs/tags/${!tag}"
done

gitlink() {
    local repo=repo_$3 sha=sha_$3
    [[ $(git -C "$1" rev-parse "HEAD:$2") == "${!sha}" ]] || { echo "Unexpected gitlink $1/$2" >&2; exit 1; }
    checkout "$1/$2" "${!repo}" "${!sha}"
}
for module in glad fast_float jinja markupsafe; do
    gitlink libplacebo "3rdparty/$module" "$module"
done
gitlink libplacebo 3rdparty/Vulkan-Headers vulkan_headers
gitlink mbedtls framework framework
gitlink freetype subprojects/dlg dlg
checkout media-kit-android-helper Predidit/media-kit-android-helper "$v_media_kit_android_helper"
mkdir -p shaderc

# Legacy optional dependencies are outside the default video graph.
[[ -n $ENCODERS_GPL ]] || exit 0
WGET=${WGET:-wget}
verify_sha() {
	local dir="$1" expected="$2"
	local actual
	actual=$(git -C "$dir" rev-parse HEAD)
	if [ "$actual" != "$expected" ]; then
		echo "ERROR: Commit SHA mismatch in deps/$dir"
		echo "  Expected: $expected"
		echo "  Got:      $actual"
		echo "  Delete deps/$dir and re-run to get a clean copy."
		exit 1
	fi
}
# libogg
[ ! -d libogg ] && $WGET https://github.com/xiph/ogg/releases/download/v${v_libogg}/libogg-${v_libogg}.tar.gz && tar -xf libogg-${v_libogg}.tar.gz && mv libogg-${v_libogg} libogg && rm libogg-${v_libogg}.tar.gz

# libvorbis
[ ! -d libvorbis ] && $WGET https://github.com/xiph/vorbis/releases/download/v${v_libvorbis}/libvorbis-${v_libvorbis}.tar.gz && tar -xf libvorbis-${v_libvorbis}.tar.gz && mv libvorbis-${v_libvorbis} libvorbis && rm libvorbis-${v_libvorbis}.tar.gz

# libvpx
if [ ! -d libvpx ]; then
	git clone --depth 1 --branch v$v_libvpx https://gitlab.freedesktop.org/gstreamer/meson-ports/libvpx.git
fi
verify_sha libvpx $sha_libvpx

# libx264
if [ ! -d libx264 ]; then
	git clone https://code.videolan.org/videolan/x264.git libx264
	git -C libx264 checkout $v_libx264
fi
verify_sha libx264 $v_libx264

# fftools_ffi
if [ ! -d fftools_ffi ]; then
	git clone https://github.com/moffatman/fftools-ffi.git fftools_ffi
	git -C fftools_ffi checkout $v_fftools_ffi
fi
verify_sha fftools_ffi $v_fftools_ffi
