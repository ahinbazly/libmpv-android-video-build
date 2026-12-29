#!/bin/bash -e

## Dependency versions

v_sdk=9123335_latest
v_ndk=30.0.16248370
v_sdk_build_tools=34.0.0


v_mpv=v0.42.0
repo_mpv=mpv-player/mpv
sha_mpv=b0841e8c4d156b8403dc1876c4cbd9011eb583f3

v_ffmpeg=n9.1
repo_ffmpeg=FFmpeg/FFmpeg
sha_ffmpeg=74e4393595cf2b5857f0da925c4e0dd74ea306e5

v_libplacebo=v7.387.0
repo_libplacebo=haasn/libplacebo
sha_libplacebo=275f7dea27924cdd34ab2e6c20e448b6bc4fab65

v_mbedtls=v3.6.8
repo_mbedtls=Mbed-TLS/mbedtls
sha_mbedtls=82e69999f91126589a28b70dd75b69fbcabe2711

v_dav1d=1.6.0
repo_dav1d=videolan/dav1d
sha_dav1d=fea5342874fecce9020b0580073962b1e4999b15

v_libass=0.17.5
repo_libass=libass/libass
sha_libass=4a05d8127f525943ebf45fdc6497c9e665947f0d

v_freetype=VER-2-15-0
repo_freetype=freetype/freetype
sha_freetype=37515cf56ba3349656049edbed89ffc6f6466f2d

v_harfbuzz=15.2.0
repo_harfbuzz=harfbuzz/harfbuzz
sha_harfbuzz=ed51d202cfd0c29372d3ee056eb0dc715688a410

v_fribidi=v1.0.18
repo_fribidi=fribidi/fribidi
sha_fribidi=15393e4937aa95bcf865d92143735746aeb654fa

v_libxml2=v2.15.4
repo_libxml2=GNOME/libxml2
sha_libxml2=96498992efa48d52b0e8b83058bd88dbdaf153c1

v_lcms2=lcms2.20
repo_lcms2=mm2/Little-CMS
sha_lcms2=7717fce0d85447ef3b2df0cca2e99207c15eeecd

v_brotli=v1.2.1
repo_brotli=google/brotli
sha_brotli=db24a98aed38a16de78cc05ca15cdd8dc2a0d92d

v_zstd=v1.6.0
repo_zstd=facebook/zstd
sha_zstd=916e8e70b33317d469a41ee837e47317807815c8

repo_glad=Dav1dde/glad
sha_glad=73db193f853e2ee079bf3ca8a64aa2eaf6459043

repo_fast_float=fastfloat/fast_float
sha_fast_float=97b54ca9e75f5303507699d27c6b4f4efe4641a1

repo_jinja=pallets/jinja
sha_jinja=15206881c006c79667fe5154fe80c01c65410679

repo_markupsafe=pallets/markupsafe
sha_markupsafe=297fc8e356e6836a62087949245d09a28e9f1b13

repo_vulkan_headers=KhronosGroup/Vulkan-Headers
sha_vulkan_headers=74d8a6cb930c68ef617b202c3ff3c59d919e086b

repo_framework=Mbed-TLS/mbedtls-framework
sha_framework=ced31491c5ec907a6be533512f19dc1779230ac1

repo_dlg=nyorain/dlg
sha_dlg=395ccad2c1e0daae535c4d20bb0a3f2424648e17

sources=(mpv ffmpeg libplacebo mbedtls dav1d libass freetype harfbuzz fribidi libxml2 lcms2 brotli zstd)

v_libogg=1.3.5
v_libvorbis=1.3.7
v_libvpx=1.13.0
v_libx264=023112c6f2f575c72e9f26274d183b70996fb542
v_fftools_ffi=10070acb2c090edda86dba431f6c281145ceb221
v_media_kit_android_helper=b768ce102cfa9b5ddec618bb939d689d1b0899fa
v_gas_preprocessor=ac1836309c2e77023c228b7184485597286289d3

sha_libvpx=d6eb9696aa72473c1a11d34d928d35a3acc0c9a9

## Dependency tree
# I would've used a dict but putting arrays in a dict is not a thing

dep_mbedtls=()
dep_dav1d=()
dep_libvorbis=(libogg)
if [ -n "$ENCODERS_GPL" ]; then
	dep_ffmpeg=(mbedtls dav1d libxml2 libvorbis libvpx libx264)
else
	dep_ffmpeg=(mbedtls dav1d libxml2 libass brotli zstd)
fi
dep_brotli=()
dep_zstd=()
dep_freetype=(harfbuzz)
dep_fribidi=()
dep_harfbuzz=()
dep_libass=(harfbuzz freetype fribidi)
dep_lua=()
dep_shaderc=()
dep_libplacebo=(shaderc lcms2)
if [ -n "$ENCODERS_GPL" ]; then
	dep_mpv=(ffmpeg libass libplacebo fftools_ffi)
else
	dep_mpv=(ffmpeg libass libplacebo)
fi
