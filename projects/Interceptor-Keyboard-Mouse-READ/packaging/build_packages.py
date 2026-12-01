#!/usr/bin/env python3
"""Package the reviewed READ demo source for vcpkg, Conan and NuGet."""

from argparse import ArgumentParser
from gzip import GzipFile
from hashlib import sha256
from io import BytesIO
from pathlib import Path
from subprocess import run
from tarfile import TarFile, TarInfo
from tempfile import TemporaryDirectory
from zipfile import ZipFile

PACKAGING = Path(__file__).resolve().parent
VERSION = "1.0.11.26"
SDK_NAME = f"Interceptor-Keyboard-Mouse-READ-SDK-{VERSION}"
SDK_SHA256 = "943fc775b9c9d19b8c552ca838a8f8f0e3db4d57fb1aca298fe28c4f8004b12d"
NUGET_ID = "TitanCSA.InterceptorKeyboardMouseRead.Native"


def read_sources(sdk):
    if sha256(sdk.read_bytes()).hexdigest() != SDK_SHA256:
        raise ValueError(f"{sdk.name}: SDK archive SHA-256 does not match the reviewed release")
    with ZipFile(sdk) as archive:
        members = {member.filename.replace(chr(92), "/"): member for member in archive.infolist()}
        return {
            path: archive.read(members[f"{SDK_NAME}/{path}"])
            for path in ("LICENSE", "InterceptorRead/InterceptorRead.h", "InterceptorRead/InterceptorRead.cpp")
        }


def write_source_archive(path, sources):
    cmake = {
        file: (PACKAGING / file).read_bytes()
        for file in ("CMakeLists.txt", "InterceptorReadConfig.cmake")
    }
    with path.open("wb") as stream, GzipFile(filename="", fileobj=stream, mode="wb", mtime=0) as compressed:
        with TarFile(fileobj=compressed, mode="w") as archive:
            for name, data in sorted((sources | cmake).items()):
                member = TarInfo(name)
                member.size = len(data)
                member.mode = 0o644
                archive.addfile(member, BytesIO(data))


def write_nuget(output, sources):
    package_inputs = ("Pack.csproj", "README.md", f"{NUGET_ID}.nuspec", f"{NUGET_ID}.targets")
    files = sources | {file: (PACKAGING / file).read_bytes() for file in package_inputs}
    with TemporaryDirectory(prefix="titancsa-read-nuget-") as directory:
        stage = Path(directory)
        for name, data in files.items():
            path = stage / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        run(["dotnet", "pack", str(stage / "Pack.csproj"), "--output", str(output)], check=True)


def main():
    parser = ArgumentParser(description=__doc__)
    parser.add_argument("sdk", type=Path, help="Reviewed GitHub demo SDK ZIP")
    parser.add_argument("output", type=Path)
    parser.add_argument("--nuget", action="store_true", help="Also build the native NuGet package")
    args = parser.parse_args()
    output = args.output.resolve()
    output.mkdir(parents=True, exist_ok=True)
    sources = read_sources(args.sdk)
    package = output / f"interceptor-keyboard-mouse-read-sdk-{VERSION}.tar.gz"
    write_source_archive(package, sources)
    print(f"{sha256(package.read_bytes()).hexdigest()}  {package.name}")
    if args.nuget:
        write_nuget(output, sources)


if __name__ == "__main__":
    main()
