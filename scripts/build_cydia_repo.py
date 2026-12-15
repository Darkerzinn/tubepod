#!/usr/bin/env python3
"""Build a small legacy-friendly Cydia repository (plain Packages + gzip)."""
from datetime import datetime, timezone
from hashlib import sha256
from pathlib import Path
import gzip
import shutil
import subprocess

ROOT = Path(__file__).resolve().parents[1]
REPO = ROOT
POOL = REPO / "pool/main/c/com.sixxdesign.tubepod"
PACKAGE_NAME = "com.sixxdesign.tubepod_0.1.0_iphoneos-arm.deb"


def checksum_line(path: Path, root: Path) -> str:
    data = path.read_bytes()
    return f" {sha256(data).hexdigest()} {len(data)} {path.relative_to(root).as_posix()}"


def main() -> None:
    build_deb = ROOT / "packages" / PACKAGE_NAME
    if not build_deb.is_file():
        raise SystemExit(f"Pacote não encontrado: {build_deb}; compile com make package primeiro.")
    POOL.mkdir(parents=True, exist_ok=True)
    shutil.copy2(build_deb, POOL / PACKAGE_NAME)
    result = subprocess.run(
        ["dpkg-scanpackages", "--multiversion", "pool", "/dev/null"],
        cwd=REPO,
        check=True,
        text=True,
        capture_output=True,
    )
    packages = REPO / "Packages"
    packages.write_text(result.stdout, encoding="utf-8")
    (REPO / "Packages.gz").write_bytes(gzip.compress(result.stdout.encode("utf-8"), compresslevel=9, mtime=0))

    timestamp = datetime.now(timezone.utc).strftime("%a, %d %b %Y %H:%M:%S +0000")
    release = [
        "Origin: SixxDesign",
        "Label: TubePod",
        "Suite: stable",
        "Codename: stable",
        "Architectures: iphoneos-arm",
        "Components: main",
        "Description: Pacotes Cydia do TubePod",
        f"Date: {timestamp}",
        "SHA256:",
        checksum_line(packages, REPO),
        checksum_line(REPO / "Packages.gz", REPO),
        "",
    ]
    (REPO / "Release").write_text("\n".join(release), encoding="utf-8")
    # Deliberately publish only plain text and gzip indexes for old Cydia/apt clients.
    for forbidden in ("Packages.xz", "Packages.zst", "Packages.lzma", "Packages.bz2"):
        path = REPO / forbidden
        if path.exists():
            path.unlink()
    print(f"OK feed: {REPO} (Packages, Packages.gz, Release, {PACKAGE_NAME})")


if __name__ == "__main__":
    main()
