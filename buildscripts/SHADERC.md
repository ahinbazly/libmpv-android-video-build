# shaderc discovery for NDK r30

The Linux NDK archive identifies itself as 30.0.16248370. Its
sources/third_party/shaderc/Android.mk builds libshaderc_combined as
libshaderc.a under the STL and ABI directories. The NDK supplies no
shaderc pkg-config file. The latest release in its CHANGES is 2022.3.
The bundled env.h has the Vulkan 1.3 enum and lacks the 1.4 enum.

scripts/shaderc.sh installs libshaderc_combined.a and writes
shaderc_combined.pc. libplacebo v7.387.0 requests shaderc >= 2019.1
in src/glsl/meson.build. A target-only pkg-config probe with the recipe's
metadata failed to find shaderc until shaderc.pc was linked to
shaderc_combined.pc in the same directory. The alias yielded
-lshaderc_combined with include and library paths under the test sysroot.

In Phase 2, create that relative alias in each target lib/pkgconfig after
installation. Check the installed shaderc/shaderc.h, inspect the archive
members with NDK LLVM tools for the selected ABI, and verify the Meson
cross-file lookup and link against the target prefix. Leave Vulkan enum
detection to libplacebo's header checks. No target compilation or linking
was performed in Phase 1.
