"""Exercise the packaged CLI and its bundled zipalign on the host OS."""

import os
from pathlib import Path
import shutil
import struct
import subprocess
import sys
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile


LIBRARY = "lib/arm64-v8a/libalignment.so"
FIXTURES = Path(__file__).resolve().parents[1] / "src/test/resources"


def library_offset(apk):
    with ZipFile(apk) as archive, apk.open("rb") as stream:
        entry = archive.getinfo(LIBRARY)
        stream.seek(entry.header_offset + 26)
        name_size, extra_size = struct.unpack("<HH", stream.read(4))
        return stream.tell() + name_size + extra_size


def make_native_apk(apk):
    # This first, uncompressed entry is the only entry requiring page alignment.
    with ZipFile(FIXTURES / "test-apks-unsigned/app-first-release-unsigned.apk") as source:
        with ZipFile(apk, "w") as dest:
            dest.writestr(LIBRARY, b"alignment fixture")
            for name in source.namelist():
                dest.writestr(name, source.read(name), compress_type=ZIP_DEFLATED)


def check_release(jar, work):
    java = shutil.which("java")
    # Prevent a preinstalled Android SDK from masking a broken bundled tool.
    env = {**os.environ, "PATH": str(Path(java).parent)}

    def cli(*args, code=0, contains=()):
        result = subprocess.run(
            [java, "-jar", str(jar), *args], cwd=work, env=env,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True,
        )
        assert result.returncode == code, result.stdout
        for message in contains:
            assert message in result.stdout, result.stdout

    source = work / "source.apk"
    make_native_apk(source)
    cli("--help", contains=("usage: uber-apk-signer", "--skipZipAlign", "--onlyVerify"))
    cli("-a", work / "missing", code=1)
    # Produce a valid legacy signature independently of the CLI under test.
    legacy = work / "legacy.apk"
    (apksigner,) = (FIXTURES.parents[1] / "main/resources/lib").glob("apksigner_*.jar")
    subprocess.run([
        java, "-jar", apksigner, "sign", "--lib-page-alignment", "4096",
        "--ks", FIXTURES / "test-debug.jks", "--ks-pass", "pass:android",
        "--out", legacy, source,
    ], check=True)
    assert library_offset(legacy) % 4096 == 0 and library_offset(legacy) % 16384 != 0
    cli("-a", legacy, "--onlyVerify", "--skipZipAlign", contains=("1 APKs and 0 errors",))
    cli("-a", legacy, "--onlyVerify", code=2, contains=("zipalign VERIFY FAILED",))

    cli("-a", source, "--ksDebug", FIXTURES / "test-debug.jks", "--debug",
        contains=("zipalign location: BUILT_IN", "zipalign success", "zipalign verified",
                  ", -P, 16, -v, 4,", ", -c, -P, 16, 4,"))
    signed = work / "source-aligned-debugSigned.apk"
    assert library_offset(signed) % 16384 == 0
    cli("-a", signed, "--onlyVerify", contains=("zipalign verified", "1 APKs and 0 errors"))
    print(f"Verified CLI exit codes 0/1/2 and native library offset {library_offset(signed)}")


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(prefix="signer smoke ") as temp:
        check_release(Path(sys.argv[1]).resolve(), Path(temp))
