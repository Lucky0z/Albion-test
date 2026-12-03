# Albion Companion — iPhone

Projeto nativo iOS em SwiftUI, preparado como projeto Xcode (`AlbionCompanion.xcodeproj`). Compatível com iPhone e destinado a iOS 17 ou posterior. A compilação final precisa ser validada no serviço macOS usado.

## Compilar pelo iPhone usando Codemagic + ESign

1. Envie o conteúdo desta pasta para a raiz do seu repositório GitHub.
2. Confirme que `codemagic.yaml` está na raiz, ao lado de `AlbionCompanion.xcodeproj`.
3. No Codemagic, abra o app/repositório e toque em **Check for configuration files**. Se necessário, atualize a lista de branches.
4. Selecione o workflow **ios-unsigned-ipa** e inicie o build.
5. Baixe o artefato `AlbionCompanion-unsigned.ipa` quando o build terminar.
6. Importe esse IPA no ESign, assine com seu certificado e instale.

O workflow gera um IPA sem assinatura para ser assinado posteriormente no ESign. A instalação depende de uma assinatura válida e compatível com seu dispositivo.

## O que o app faz

- Minimap independente com zoom.
- Filtros por categoria, tier, raridade e encantamento.
- Lista pesquisável de entidades importadas.
- Importação de mapas JSON pelo seletor de arquivos do iOS.
- Preferências de exibição na interface.

## Limites importantes

Este companion não é um mod injetado no Albion Online. Não lê memória do jogo, não extrai offsets, não revela jogadores ou recursos ocultos e não recebe posições em tempo real do servidor. O mapa exibido é composto por dados de demonstração ou por dados JSON fornecidos pelo usuário.

## Formato JSON

Veja `sample-map.json` para um exemplo importável. `x` e `y` são coordenadas normalizadas de 0 a 1. `kind`: `resource`, `player` ou `landmark`.
