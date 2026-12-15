# Changelog

## 0.2.1 — correção de carregamento do player

- Corrige a inicialização do player incorporado com o callback oficial `onYouTubeIframeAPIReady`.
- Registra a ponte nativa antes de carregar o HTML e adiciona timeout e mensagens para falhas de rede/WebKit.
- Mantém a compatibilidade com iPod touch 5, iOS 9 e armv7.

## 0.2.0 — busca UIKit e vídeos populares

- Busca, navegação e resultados em telas e controles UIKit nativos.
- Integração direta com a YouTube Data API v3: pesquisa por `search.list` e vídeos populares do Brasil por `videos.list`.
- Miniaturas e metadados nos resultados; paginação de busca.
- Player oficial incorporado preservado em `WKWebView`; sem download ou armazenamento de vídeos.
- Compatibilidade do pacote mantida em iPod touch 5, iOS 9 e armv7.

## 0.1.0 — revisão de publicação

- Player UIKit para iPod touch 5 / iOS 9 / armv7.
- Abertura de vídeos e playlists por link ou ID; pesquisa no YouTube.
- Histórico local, favoritos, controles de reprodução e orientação retrato/paisagem.
- Identidade visual e ícones legados para o bundle, com pacote Cydia gzip.
- Teste de instalação e reprodução em aparelho físico ainda pendente.
