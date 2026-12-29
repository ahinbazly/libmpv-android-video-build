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

The shaderc recipe now creates the relative alias and checks the installed
header and ELF machine of the archive members. libplacebo probes env.h
through shaderc.h and uses PL_HAVE_SHADERC_VK_1_4 or PL_HAVE_SHADERC_VK_1_3
in src/glsl/spirv_shaderc.c. The r30 compiler selects 1.3 while the
Vulkan loader uses separate 1.4 headers. Verify the real links in Phase 2B.
