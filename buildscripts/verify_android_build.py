"""Audit stripped Android release bytes. Use --self-test for Phase 0 replay."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import tempfile
import zipfile

from contract import SYMBOLS, check_config

ROOT = Path(__file__).resolve().parent
MACHINES = {"arm64-v8a": (64, 183), "armeabi-v7a": (32, 40), "x86": (32, 3), "x86_64": (64, 62)}
SYSTEM = set("libm.so libandroid.so libmediandk.so libdl.so libvulkan.so libOpenSLES.so "
             "libEGL.so libc.so liblog.so libGLESv2.so libGLESv3.so libz.so".split())


def require(ok, message):
    if not ok:
        raise ValueError(message)


def elf(tool, path, abi):
    data = path.read_bytes()
    header = data[:20]
    bits, machine = MACHINES[abi]
    require(header[:6] == b"\x7fELF" + bytes([bits // 32, 1]) and
            header[16:20] == bytes([3, 0, machine, 0]), f"{abi}: wrong ELF type or architecture")
    text = subprocess.check_output([tool, "-W", "-l", "-d", "--dyn-syms", path], text=True)
    alignment = [int(row.split()[-1], 0) for row in text.splitlines() if row.strip().startswith("LOAD ")]
    require(alignment and min(alignment) >= 16384, f"{path}: LOAD {alignment}")
    require(re.findall(r"\(SONAME\).*?\[(.*?)\]", text) == [path.name], f"{path}: SONAME")
    needed = re.findall(r"\(NEEDED\).*?\[(.*?)\]", text)
    require(needed and set(needed) <= SYSTEM, f"{path}: DT_NEEDED {needed}")
    exports = set()
    for row in text.splitlines():
        fields = row.split()
        if (len(fields) >= 8 and fields[3] == "FUNC" and fields[4] in ("GLOBAL", "WEAK")
                and fields[5] in ("DEFAULT", "PROTECTED") and fields[6].isdigit()
                and ("@" not in fields[7] or "@@" in fields[7])):
            exports.add(fields[7].split("@")[0])
    if path.name == "libmpv.so":
        for lib in "avcodec avformat avutil avfilter swscale swresample".split():
            require(f"lib{lib} license: LGPL version 3 or later".encode() in data, f"{abi}: {lib} license")
        require(set(SYMBOLS) <= exports, f"{abi}: missing {sorted(set(SYMBOLS)-exports)}")
    else:
        require(not exports.intersection(SYMBOLS), f"{abi}: duplicate runtime")
    return dict(min_alignment=min(alignment), needed=needed, exported_functions=len(exports))


def link_consumer(tool, abi, path):
    triples = {"arm64-v8a": "aarch64-linux-android", "armeabi-v7a": "armv7a-linux-androideabi",
               "x86": "i686-linux-android", "x86_64": "x86_64-linux-android"}
    source = path.with_suffix(".c")
    source.write_text("#include <mpv/client.h>\n#include <libavformat/avformat.h>\n"
                      "int main(void) { return mpv_client_api_version() != 0x20006 || "
                      "(avformat_version() >> 16) != 63; }\n")
    clang = Path(tool).with_name(triples[abi] + "26-clang")
    subprocess.run([clang, "-I", ROOT / "prefix" / abi / "include", source, path,
                    "-o", path.parent / "consumer"], check=True)


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--readelf", default="llvm-readelf")
    args = parser.parse_args()
    base = json.loads((ROOT / "baseline-jars.json").read_text())
    directory = ROOT / "deps/baseline" if args.self_test else ROOT
    require({p.name for p in directory.glob("*.jar")} == set(base), "expected exactly four frozen JARs")
    results = {}
    for abi in MACHINES:
        jar = directory / f"default-{abi}.jar"
        old = base[jar.name]
        size, sha = jar.stat().st_size, digest(jar)
        if args.self_test:
            require(sha == old["sha256"] and size == old["bytes"], f"unauthenticated {jar}")
        else:
            folder = ROOT / "audit" / abi / "ffmpeg"
            flags = (folder / "configure.normalized").read_text()
            require({"--enable-version3", "--enable-libass", "--enable-libbrotli", "--enable-libzstd",
                     "--enable-decoder=adpcm*"} <= set(flags.splitlines()), f"{abi}: normalized flags")
            check_config(folder, (folder / "configure.log").read_text() + "\n" + flags, android=True)
        files = {}
        with tempfile.TemporaryDirectory() as temp, zipfile.ZipFile(jar) as archive:
            names = [f"lib/{abi}/{lib}.so" for lib in ("libmediakitandroidhelper", "libmpv")]
            require(sorted(archive.namelist()) == names, f"{jar}: wrong entries")
            for name in names:
                path = Path(temp) / Path(name).name
                path.write_bytes(archive.read(name))
                files[path.name] = elf(args.readelf, path, abi)
                if not args.self_test and path.name == "libmpv.so":
                    require(b"FFmpeg version n9.1\0" in path.read_bytes(), f"{abi}: version")
                    link_consumer(args.readelf, abi, path)
        results[jar.name] = dict(bytes=size, sha256=sha, delta_bytes=size-old["bytes"],
                                 symbols_pass=True, libraries=files)
        print(f"PASS {abi}: two ELF files, {len(SYMBOLS)} required exports")
    if not args.self_test:
        manifest = ROOT / "native-manifest.json"
        locks = (ROOT / "include/depinfo.sh").read_text()
        pins = dict(re.findall(r"^(\w+)=(\S+)$", locks, re.M))
        sources = {k[4:]: dict(commit=v, version=pins.get("v_" + k[4:]))
                   for k, v in pins.items() if k.startswith("sha_") and k != "sha_libvpx"}
        report = dict(sources=sources, ndk=pins["v_ndk"], api=26,
                      version="0.42.subx.3.0", baseline="v1.2.6-subx2", jars=results,
                      required_symbols=SYMBOLS, license="LGPL version 3 or later",
                      revision=os.getenv("GITHUB_SHA") or subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
                      patches={str(p.relative_to(ROOT)): digest(p) for p in ROOT.glob("patches/**/*.patch")})
        manifest.write_text(json.dumps(report, indent=2, sort_keys=True) + "\n")
        (ROOT / "checksums.sha256").write_text("".join(
            f"{digest(ROOT / name)}  {name}\n" for name in sorted([*results, manifest.name])))


if __name__ == "__main__":
    main()
