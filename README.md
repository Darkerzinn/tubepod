<div align="center">
  <img src="assets/brand/TubePod-icon.png" alt="Ícone TubePod" width="132" />
  <h1>TubePod</h1>
  <p><strong>Vídeos do YouTube com interface UIKit nativa para o iPod touch 5.</strong></p>
  <p>UIKit nativo · iOS 9+ · armv7 · versão 0.2.0</p>
</div>

O release 0.2.0 adiciona busca e resultados nativos, além de vídeos públicos populares do Brasil na Home. A busca usa [`search.list`](https://developers.google.com/youtube/data/reference/rest/v3/search/list) e a Home consulta [`videos.list`](https://developers.google.com/youtube/data/reference/rest/v3/videos/list) da YouTube Data API v3. A reprodução acontece pelo player oficial incorporado em `WKWebView`; o app não baixa nem armazena vídeos.

![Prévia da página pública do TubePod 0.2.0](preview/tubepod-page-preview.png)

## O que há no app

- Busca de vídeos dentro do app e lista de resultados com miniaturas e metadados em UIKit.
- Sugestões de vídeos públicos populares no Brasil; não é um feed personalizado de uma conta do YouTube.
- Histórico recente e favoritos salvos localmente no aparelho.
- Reprodução no player incorporado oficial do YouTube.
- Interface em retrato e paisagem, dimensionada para o iPod touch 5.

## Compatibilidade

| Item | Alvo |
| --- | --- |
| Dispositivo | iPod touch 5 (`iPod5,1`) |
| Sistema | iOS 9.0 ou superior; alvo original iOS 9.3.5 |
| Arquitetura | `armv7` / `iphoneos-arm` |
| Identificador | `com.sixxdesign.tubepod` |
| Versão | `0.2.0` |

A compatibilidade do player depende das regras e da disponibilidade atuais do YouTube. Vídeos privados, removidos ou com incorporação desativada não serão reproduzidos. A API pública fornece vídeos populares por região, não as recomendações personalizadas da conta.

### Chave da API

O build lê `YOUTUBE_API_KEY` do ambiente e injeta a chave somente no `Info.plist` gerado. Ela não é gravada no código-fonte, mas fica dentro do binário distribuído e pode ser extraída do `.deb`. Restrinja a chave à YouTube Data API v3, monitore a cota e não publique um pacote com uma chave cuja exposição você não autorize.

## Instalação pelo Cydia

Adicione esta fonte no Cydia:

```text
https://darkerzinn.github.io/tubepod/
```

Em seguida, procure **TubePod** e instale. O feed publica `Packages` sem compactação e `Packages.gz` para clientes antigos do Cydia/apt; versões anteriores permanecem no índice. O `.deb` usa `control.tar.gz` e `data.tar.gz`. O feed não inclui `Release.gpg`, portanto não tem assinatura criptográfica.

## Compilar localmente

Requisitos: Theos em `~/theos`, SDK `iPhoneOS16.5.sdk` com suporte a `armv7`, LLVM para Linux, `dpkg-deb` e Python 3.

```sh
export THEOS="$HOME/theos"
export PATH="$THEOS/toolchain/linux/iphone/bin:$PATH"
read -s -p "Chave da YouTube Data API v3: " YOUTUBE_API_KEY
printf '\n'
export YOUTUBE_API_KEY
make clean
make package FINALPACKAGE=1
python3 scripts/validate_tubepod.py packages/com.sixxdesign.tubepod_0.2.0_iphoneos-arm.deb
python3 scripts/build_cydia_repo.py
python3 scripts/validate_cydia_repo.py
unset YOUTUBE_API_KEY
```

O artefato será criado em `packages/`. Para regenerar os ícones e o PSD de marca, execute `python3 scripts/prepare_publication.py`.

## Estrutura

- `Sources/` — código Objective-C/UIKit, API oficial e helper do player.
- `Resources/` — telas de abertura, ícones do app e template do player.
- `Packages`, `Packages.gz`, `Release` e `pool/` — feed Cydia na raiz para GitHub Pages.
- `assets/brand/` — ícone-fonte, exportação PNG e PSD em camadas.
- `preview/` — página de apresentação e imagem da prévia.

## Projeto independente

TubePod é um projeto independente de SixxDesign, sem vínculo ou endosso do YouTube, Google ou Apple. A instalação pressupõe um aparelho compatível com jailbreak. O pacote e o feed 0.2.0 foram validados localmente; a instalação e a reprodução finais ainda precisam ser testadas em um iPod touch físico.

O helper `youtube-ios-player-helper` incluído deriva da versão 1.0.4 e mantém sua licença Apache 2.0 em [`YOUTUBE-HELPER-LICENSE`](YOUTUBE-HELPER-LICENSE).
