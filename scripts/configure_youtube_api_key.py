#!/usr/bin/env python3
"""Inject a locally supplied YouTube Data API key into a staged app bundle."""
import os
import plistlib
import sys
from pathlib import Path


def main() -> None:
    if len(sys.argv) != 2:
        raise SystemExit("uso: configure_youtube_api_key.py <Info.plist>")
    plist_path = Path(sys.argv[1])
    if not plist_path.is_file():
        raise SystemExit(f"Info.plist não encontrado: {plist_path}")
    try:
        info = plistlib.loads(plist_path.read_bytes())
    except Exception as exc:
        raise SystemExit(f"Info.plist inválido: {exc}")
    if not isinstance(info, dict):
        raise SystemExit("Info.plist precisa conter um dicionário")

    api_key = os.environ.get("YOUTUBE_API_KEY", "").strip()
    info["TubePodYouTubeAPIKey"] = api_key
    plist_path.write_bytes(plistlib.dumps(info, fmt=plistlib.FMT_XML, sort_keys=False))
    if api_key:
        print("Chave da YouTube Data API configurada no bundle de build local.")
    else:
        print("Chave da YouTube Data API ausente; o app compilará, mas busca e sugestões ficam inativas até configurar a chave.")


if __name__ == "__main__":
    main()
