<div align="center">
  <img src="assets/brand/TubePod-icon.png" alt="Ícone TubePod" width="132" />
  <h1>TubePod</h1>
  <p><strong>Um player independente de vídeos do YouTube para o iPod touch 5.</strong></p>
  <p>UIKit nativo · iOS 9+ · armv7 · versão 0.1.0</p>
</div>

O TubePod traz uma interface leve para abrir vídeos e playlists do YouTube em um iPod touch 5. A reprodução é feita pelo player incorporado do YouTube dentro do app; o projeto não baixa vídeos nem oferece reprodução offline.

![Prévia local da página de apresentação do TubePod](preview/tubepod-page-preview.png)

## O que já está no app

- Abrir vídeos e playlists a partir de um link ou ID.
- Pesquisar vídeos pelo próprio YouTube.
- Consultar o histórico recente e guardar favoritos no aparelho.
- Controles para reproduzir, pausar e avançar ou voltar 10 segundos.
- Interface UIKit para retrato e paisagem, dimensionada para o iPod touch 5.

## Compatibilidade

| Item | Alvo |
| --- | --- |
| Dispositivo | iPod touch 5 (`iPod5,1`) |
| Sistema | iOS 9.0 ou superior; alvo original iOS 9.3.5 |
| Arquitetura | `armv7` / `iphoneos-arm` |
| Identificador | `com.sixxdesign.tubepod` |
| Versão | `0.1.0` |

A compatibilidade do player depende também das regras e da disponibilidade atuais do YouTube. Vídeos privados, removidos ou com incorporação desativada não serão reproduzidos. A busca é feita no site público do YouTube dentro de um WebView legado e não usa uma chave de API própria.

## Instalação pelo Cydia

Adicione esta fonte no Cydia:

```text
https://darkerzinn.github.io/tubepod/
```

Em seguida, procure **TubePod** e instale. O feed inclui `Packages` sem compactação e `Packages.gz` para conservar compatibilidade com versões antigas do Cydia/apt. O `.deb` desta revisão usa `control.tar.gz` e `data.tar.gz`. O feed preparado não inclui `Release.gpg`, portanto ainda não tem assinatura criptográfica.

## Compilar localmente

Requisitos: Theos em `~/theos`, SDK `iPhoneOS16.5.sdk` com suporte a `armv7`, LLVM para Linux, `dpkg-deb` e Python 3.

```sh
export THEOS="$HOME/theos"
export PATH="$THEOS/toolchain/linux/iphone/bin:$PATH"
make clean
make package FINALPACKAGE=1
python3 scripts/validate_tubepod.py packages/com.sixxdesign.tubepod_0.1.0_iphoneos-arm.deb
```

O artefato será criado em `packages/`. Para regenerar os ícones e o PSD de marca, execute `python3 scripts/prepare_publication.py`. Para atualizar o feed local após o build, execute `python3 scripts/build_cydia_repo.py`.

## Estrutura

- `Sources/` — código Objective-C/UIKit e o helper do player.
- `Resources/` — telas de abertura, ícones do app e template do player.
- `Packages`, `Packages.gz`, `Release` e `pool/` — feed Cydia na raiz para GitHub Pages.
- `assets/brand/` — ícone-fonte, exportação PNG e PSD em camadas.
- `preview/` — página local de apresentação e imagem da prévia.

## Projeto independente

TubePod é um projeto independente de SixxDesign, sem vínculo ou endosso do YouTube, Google ou Apple. A reprodução usa o player incorporado oficial e permanece sujeita às políticas do serviço. A instalação pressupõe um aparelho compatível com jailbreak. A versão 0.1.0 foi validada quanto ao bundle, ao executável armv7, aos recursos e ao formato do pacote; o teste final de instalação e reprodução no aparelho físico ainda precisa ser feito.

O helper `youtube-ios-player-helper` incluído deriva da versão 1.0.4 e mantém sua licença Apache 2.0 em [`YOUTUBE-HELPER-LICENSE`](YOUTUBE-HELPER-LICENSE).
