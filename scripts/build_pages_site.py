#!/usr/bin/env python3
"""Create a production-ready root index.html from the local review preview."""
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "preview/index.html"
TARGET = ROOT / "index.html"


def main() -> None:
    html = SOURCE.read_text(encoding="utf-8")
    replacements = {
        "../assets/brand/TubePod-icon.png": "assets/brand/TubePod-icon.png",
        "../README.md": "README.md",
        "PRÉVIA LOCAL · NÃO PUBLICADO": "TubePod 0.1.0 · iOS 9",
        "Ver destinos propostos": "Adicionar no Cydia",
        "Antes de publicar": "Instalação pelo Cydia",
        "Destinos propostos": "Instale o TubePod",
        "Estes endereços estão reservados na prévia para sua revisão. O repositório e o feed ainda não foram publicados.": "Instale pelo Cydia usando a fonte do projeto ou consulte o GitHub para acessar o código, o pacote e as instruções.",
        "· prévia local</div>": "· feito para iPod touch 5</div>",
    }
    for old, new in replacements.items():
        if old not in html:
            raise SystemExit(f"Texto-base não encontrado na prévia: {old}")
        html = html.replace(old, new)
    TARGET.write_text(html, encoding="utf-8")
    print(f"OK GitHub Pages: {TARGET}")


if __name__ == "__main__":
    main()
