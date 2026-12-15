#!/usr/bin/env python3
"""Validate the generated TubePod Cydia feed and its gzip-only index formats."""
import gzip
import hashlib
import re
import subprocess
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
FORBIDDEN = {"Packages.xz", "Packages.zst", "Packages.lzma", "Packages.bz2"}
REQUIRED_VERSIONS = {"0.1.0", "0.2.0", "0.2.1"}


def fail(message: str) -> None:
    raise SystemExit("ERRO feed TubePod: " + message)


def main() -> None:
    packages = ROOT / "Packages"
    compressed = ROOT / "Packages.gz"
    release = ROOT / "Release"
    icon = ROOT / "CydiaIcon.png"
    for path in (packages, compressed, release, icon):
        if not path.is_file():
            fail(f"arquivo ausente: {path.name}")
    for name in FORBIDDEN:
        if (ROOT / name).exists():
            fail(f"índice em formato não previsto para clientes legados: {name}")
    if gzip.decompress(compressed.read_bytes()) != packages.read_bytes():
        fail("Packages.gz não corresponde ao Packages simples")

    record = packages.read_text(encoding="utf-8")
    filenames = re.findall(r"^Filename: (.+)$", record, re.MULTILINE)
    if not filenames:
        fail("o feed não lista nenhum pacote")

    versions = set()
    for filename in filenames:
        listed_deb = ROOT / filename
        if not listed_deb.is_file():
            fail(f"pacote listado não existe: {filename}")
        metadata_output = subprocess.run(
            ["dpkg-deb", "-f", str(listed_deb), "Package", "Version", "Architecture"],
            check=True,
            text=True,
            capture_output=True,
        ).stdout
        metadata = dict(line.split(": ", 1) for line in metadata_output.splitlines() if ": " in line)
        if metadata.get("Package") != "com.sixxdesign.tubepod" or metadata.get("Architecture") != "iphoneos-arm":
            fail(f"identidade do pacote não bate com o feed: {metadata_output.strip()}")
        versions.add(metadata.get("Version", ""))
        archive = subprocess.run(["ar", "t", str(listed_deb)], check=True, text=True, capture_output=True).stdout
        if "control.tar.gz" not in archive or "data.tar.gz" not in archive:
            fail(f"o .deb não está usando compactação gzip compatível: {filename}")

    missing = REQUIRED_VERSIONS - versions
    if missing:
        fail("versões esperadas ausentes do histórico do feed: " + ", ".join(sorted(missing)))

    release_text = release.read_text(encoding="utf-8")
    expected = {"Packages": packages, "Packages.gz": compressed}
    for name, path in expected.items():
        match = re.search(rf"^ ([0-9a-f]{{64}}) (\d+) {re.escape(name)}$", release_text, re.MULTILINE)
        if not match:
            fail(f"checksum do Release ausente para {name}")
        digest, size = match.groups()
        content = path.read_bytes()
        if digest != hashlib.sha256(content).hexdigest() or int(size) != len(content):
            fail(f"checksum/tamanho do Release incorreto para {name}")

    with Image.open(icon) as image:
        if image.size != (64, 64):
            fail(f"CydiaIcon precisa ter 64×64 px; encontrei {image.size}")
    print(f"OK feed Cydia: versões {', '.join(sorted(versions))}, Packages simples + gzip, Release íntegro, CydiaIcon 64×64.")


if __name__ == "__main__":
    main()
