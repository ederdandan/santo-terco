# Santo Terço

App Android em Flutter, 100% offline e sem backend, para rezar o Santo Terço
sem olhar para a tela: o fiel avança as contas pelos botões de volume
(inclusive com a tela apagada), por toque cego ou deixa o app guiar sozinho
com sinais sonoros e narração opcional. Durante cada dezena, pinturas sacras
do mistério passam na tela.

## O que tem na v1 (MVP)

- Terço mariano (71 passos) com os mistérios do dia (Rosarium Virginis
  Mariae n. 38), Terço da Divina Misericórdia (63 passos) e Terço Livre
  (contador 1–50, padrão 50).
- 3 modos: botões de volume, toque na tela e guiado pelo som (8–40 s por
  Ave-Maria, padrão 18 s), com modo bolso.
- Calendário litúrgico offline (Computus, Quaresma, Advento, Natal) e regra
  de domingo com toggle.
- 60 pinturas em domínio público (3 por mistério, Wikimedia Commons) +
  imagem de Jesus Misericórdia. Rotação MVP: Ave-Marias 1–4 imagem 1,
  5–7 imagem 2, 8–10 imagem 3.
- 3 temas (Pergaminho, Azul Mariano, Noite), histórico com calendário
  mensal e sequência de dias.
- Narração via TTS do Android (pt-BR), vibração e sons sintetizados
  (tic de madeira, sino, sino triplo).

## Build

A cada push na `main`, o GitHub Actions roda `flutter analyze`,
`flutter test` e `flutter build apk --release`, e publica o APK como
artefato do workflow. O APK é assinado com a chave de debug (não há
keystore configurado) — serve para instalar e testar; para a Play Store
será preciso configurar a assinatura de release.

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
- Instalação do APK e funcionamento em modo avião.

## Estrutura

```
lib/
  main.dart
  data/        # modelos e carregamento dos JSONs
  engine/      # passos, máquina de estados, calendário litúrgico
  hardware/    # audio_service, vibração/sons, TTS, canal do volume
  ui/screens/  # início, terço, bolso, guiado, conclusão, ajustes, histórico
  ui/widgets/  # galeria, contas, indicador de dezenas, rodapé
assets/
  data/oracoes.json  misterios.json  imagens.json
  images/misterios/<id>/01.webp …
  sounds/tic.wav  sino.wav  sino_triplo.wav
  fonts/  (Cinzel, Cormorant Garamond, Inter — OFL)
```

Especificação completa em `SPEC.md` (na raiz do workspace) e protótipo
visual em `design/telas/`.
