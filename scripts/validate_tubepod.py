#!/usr/bin/env python3
"""Validate TubePod's armv7/iOS 9 app bundle and Cydia package."""
import plistlib
import stat
import struct
import subprocess
import sys
import tempfile
from pathlib import Path

APP_NAME = "TubePod.app"
BUNDLE_ID = "com.sixxdesign.tubepod"
VERSION = "0.2.1"
EXPECTED = {
    "Default-568h": {"orientation": "Portrait", "size": "{320, 568}", "pixels": (640, 1136)},
    "Default-Landscape-568h": {"orientation": "Landscape", "size": "{568, 320}", "pixels": (1136, 640)},
}
EXPECTED_ICONS = {
    "TubePodIcon-57": (57, 57),
    "TubePodIcon-114": (114, 114),
    "TubePodIcon-60": (60, 60),
    "TubePodIcon-120": (120, 120),
}


def fail(message):
    raise SystemExit("ERRO validação TubePod: " + message)


def png_size(path):
    with path.open("rb") as stream:
        header = stream.read(24)
    if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        fail(f"arquivo não é PNG válido: {path.name}")
    return struct.unpack(">II", header[16:24])


def inspect_app(app):
    plist_path = app / "Info.plist"
    if not plist_path.is_file():
        fail("Info.plist ausente")
    if stat.S_IMODE(plist_path.stat().st_mode) != 0o644:
        fail("Info.plist precisa estar em modo 0644")
    try:
        info = plistlib.loads(plist_path.read_bytes())
    except Exception as error:
        fail(f"Info.plist ilegível: {error}")
    if info.get("CFBundleIdentifier") != BUNDLE_ID:
        fail("bundle ID incorreto")
    if info.get("CFBundleExecutable") != "TubePod":
        fail("executável do app incorreto")
    if info.get("CFBundleShortVersionString") != VERSION:
        fail("versão do app incorreta")
    if info.get("MinimumOSVersion") != "9.0":
        fail("mínimo de iOS precisa ser 9.0")
    if not isinstance(info.get("TubePodYouTubeAPIKey"), str):
        fail("configuração TubePodYouTubeAPIKey ausente no Info.plist")
    if 1 not in info.get("UIDeviceFamily", []):
        fail("UIDeviceFamily não inclui iPhone/iPod touch")
    if "armv7" not in info.get("UIRequiredDeviceCapabilities", []):
        fail("UIRequiredDeviceCapabilities não declara armv7")
    orientations = set(info.get("UISupportedInterfaceOrientations", []))
    needed = {"UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft", "UIInterfaceOrientationLandscapeRight"}
    if not needed.issubset(orientations):
        fail("retrato e as duas orientações de paisagem precisam estar habilitados")
    declared_icons = set(info.get("CFBundleIconFiles", []))
    if not set(EXPECTED_ICONS).issubset(declared_icons):
        fail("CFBundleIconFiles não declara os tamanhos legados esperados")
    primary_icon = info.get("CFBundleIcons", {}).get("CFBundlePrimaryIcon", {})
    if not set(EXPECTED_ICONS).issubset(set(primary_icon.get("CFBundleIconFiles", []))):
        fail("CFBundleIcons não declara os tamanhos esperados")
    for name, expected_size in EXPECTED_ICONS.items():
        icon_path = app / f"{name}.png"
        if not icon_path.is_file() or png_size(icon_path) != expected_size:
            fail(f"ícone ausente ou com dimensão incorreta: {name}.png")
    launches = info.get("UILaunchImages")
    if not isinstance(launches, list):
        fail("UILaunchImages ausente; iOS pode iniciar em compatibilidade 3,5 polegadas")
    entries = {entry.get("UILaunchImageName"): entry for entry in launches if isinstance(entry, dict)}
    for name, expected in EXPECTED.items():
        entry = entries.get(name)
        if not entry:
            fail(f"registro de launch image ausente: {name}")
        if entry.get("UILaunchImageOrientation") != expected["orientation"] or entry.get("UILaunchImageSize") != expected["size"]:
            fail(f"orientação/tamanho lógico incorreto em {name}")
        asset = app / f"{name}@2x.png"
        if not asset.is_file():
            fail(f"recurso não empacotado: {asset.name}")
        actual = png_size(asset)
        if actual != expected["pixels"]:
            fail(f"dimensão inválida em {asset.name}: {actual}; esperada {expected['pixels']}")
    if not (app / "YTPlayerView-iframe-player.html").is_file():
        fail("template do player do YouTube não foi incluído")
    executable = app / "TubePod"
    if not executable.is_file() or not executable.stat().st_mode & stat.S_IXUSR:
        fail("executável do app ausente ou sem permissão de execução")
    description = subprocess.run(["file", str(executable)], check=True, text=True, capture_output=True).stdout
    if "Mach-O" not in description or "arm" not in description.lower():
        fail(f"executável não aparenta ser Mach-O armv7: {description.strip()}")
    print("OK TubePod: Mach-O armv7, iOS 9+, bundle 0.2.1, 4 ícones, API configurável, player e launch images retrato/paisagem.")


def main():
    if len(sys.argv) != 2:
        fail("uso: validate_tubepod.py <diretório TubePod.app ou arquivo .deb>")
    target = Path(sys.argv[1]).resolve()
    if target.is_dir() and target.name == APP_NAME:
        inspect_app(target)
        return
    if not target.is_file() or target.suffix != ".deb":
        fail("informe um bundle TubePod.app ou um arquivo .deb")
    metadata = subprocess.run(["dpkg-deb", "-f", str(target), "Package", "Version", "Architecture", "Depends"], check=True, text=True, capture_output=True).stdout
    if "com.sixxdesign.tubepod" not in metadata or "0.2.1" not in metadata or "iphoneos-arm" not in metadata:
        fail(f"metadados do .deb inesperados: {metadata.strip()}")
    archive = subprocess.run(["ar", "t", str(target)], check=True, text=True, capture_output=True).stdout
    if "control.tar.gz" not in archive or "data.tar.gz" not in archive:
        fail("o .deb precisa usar control.tar.gz e data.tar.gz para clientes Cydia antigos")
    with tempfile.TemporaryDirectory(prefix="tubepod-check-") as directory:
        subprocess.run(["dpkg-deb", "-x", str(target), directory], check=True)
        inspect_app(Path(directory) / "Applications" / APP_NAME)


if __name__ == "__main__":
    main()
