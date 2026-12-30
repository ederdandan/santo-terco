# Santo Terço

App Android em Flutter para rezar o Santo Terço sem olhar para a tela:
o fiel avança as contas pelos botões de volume (inclusive com a tela
apagada), por toque ou deixa o app guiar sozinho com sinais sonoros e
narração opcional. Rezar é 100% offline e sem conta; a internet só é
usada no modo TV (receptor web pareado por código/QR). Durante cada
dezena, pinturas sacras do mistério passam na tela, uma por Ave-Maria.

## O que tem

- Terço mariano (71 passos) com os mistérios do dia (Rosarium Virginis
  Mariae n. 38) — e botão "Rezar outro terço" para rezar qualquer
  conjunto em qualquer dia —, Rosário completo de 3 terços (191 passos)
  ou 4 (251), com pausa entre os conjuntos e "Continuar de onde parou".
- Devoções: Divina Misericórdia (63 passos), São Miguel Arcanjo,
  São José, Lágrimas de Nossa Senhora, Espírito Santo, Santa
  Teresinha e Terço Livre (contador), com favoritas.
- Rosário Meditado de Montfort: ponto de meditação em cada conta
  (interruptores independentes para meditação e pinturas). Os pontos
  dos Mistérios Luminosos foram criados por IA e são marcados como
  tal no app — o texto original de Montfort não os contém.
- 3 modos: botões de volume, toque na tela e guiado pelo som (8–40 s
  por Ave-Maria, padrão 18 s), com modo bolso e troca de modo durante
  a oração.
- Calendário litúrgico offline (Computus, Quaresma, Advento, Natal) e
  regra de domingo pelo tempo litúrgico, com toggle nos Ajustes.
- 207 pinturas com obra/artista/ano/fonte e licença registrada
  (10 por mistério, uma para cada Ave-Maria, + Misericórdia e
  devoções). Galeria separando as imagens do app (não deletáveis) das
  imagens do usuário, que podem entrar na rotação das dezenas.
- Modo TV: receptor web em ederdandan.github.io/santo-terco pareado
  por código de 6 dígitos/QR (a TV apresenta pintura, mistério e
  conta; o celular pode apagar e comandar pelo volume) e "Rezar pelo
  site" para acompanhar com o terço na mão.
- 3 temas (Pergaminho, Azul Mariano, Noite), histórico com calendário
  mensal, sequência de dias e marcação manual "Rezei fora do app"
  para controle de orações rezadas sem o app.
- Narração via TTS do Android (pt-BR), vibração e sons sintetizados
  (tic de madeira, sino, sino triplo).

## Build

A cada push na `main`, o GitHub Actions roda `flutter analyze`,
`flutter test` e `flutter build apk --release --target-platform
android-arm64`, e publica o APK como artefato do workflow. Push de tag
`v*` gera também a release no GitHub com o APK nomeado
`santo-terco-vX.Y.Z.apk`. O APK é assinado sempre com a mesma chave
(segredo do repositório), então cada versão instala por cima da
anterior, sem desinstalar.

Local:

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Testar no aparelho (itens que só dá para validar no celular)

- Volume + / − com a tela apagada e o celular no bolso, sem mudar o
  volume do sistema (em Xiaomi e alguns Samsung pode ser preciso isentar
  o app da otimização de bateria, em Ajustes).
- Vibração, sino e notificação/tela de bloqueio com o mistério atual.
- Narração offline (depende da voz pt-BR instalada no aparelho).
- Pareamento com a TV (QR/código) e controle remoto no "Rezar pelo site".
- Instalação do APK por cima da versão anterior e funcionamento em
  modo avião (exceto o modo TV).

## Estrutura

```
lib/
  main.dart
  data/        # modelos, JSONs e galeria do usuário
  engine/      # passos, máquina de estados, calendário litúrgico
  hardware/    # audio_service, vibração/sons, TTS, canal do volume
  tv/          # receptor de TV (pareamento e estado da apresentação)
  ui/screens/  # início, terço, bolso, guiado, conclusão, ajustes, histórico
  ui/widgets/  # galeria, contas, indicador de dezenas, rodapé
docs/          # site: receptor de TV + "Rezar pelo site" (GitHub Pages)
assets/
  data/oracoes.json  misterios.json  imagens.json  montfort.json
  images/misterios/<id>/01.webp …
  sounds/tic.wav  sino.wav  sino_triplo.wav
  fonts/  (Cinzel, Cormorant Garamond, Inter — OFL)
```

Especificação completa em `SPEC.md` (na raiz do workspace) e protótipo
visual em `design/telas/`.
