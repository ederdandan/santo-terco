# Santo Terço — spec de produto e design (Flutter, Android)

Dec 10, 2026 · @Ederssilva

## Visão geral

App Android em Flutter, 100% offline e sem backend, para rezar o Santo Terço sem olhar para a tela: o fiel avança as contas pelos botões de volume (inclusive com a tela apagada), por toque cego ou deixa o app guiar sozinho com sinais sonoros e narração opcional. Durante cada dezena, pinturas sacras do mistério passam na tela.

- **Nome provisório:** Santo Terço PWA (alternativas: Rosarium, Terço na Mão).
- **Público:** fiéis, catequizandos e famílias; quem reza caminhando, no transporte, dirigindo ou antes de dormir.
- **Plataforma:** APK Android instalado manualmente, gerado pelo GitHub Actions; Play Store opcional depois. iOS fora do escopo da v1.
- **Idioma:** português do Brasil.
- **Princípio de design:** rezar sem olhar. Volume para avançar, vibração e sons para saber onde está, imagens para contemplar quando olhar.

## Regras litúrgicas e conteúdo

Ao abrir, o app lê a data local e pré-seleciona os mistérios do dia, conforme a distribuição sugerida na *Rosarium Virginis Mariae* (n. 38). O usuário pode trocar a qualquer momento.

| Dia | Mistérios | Ajuste por tempo litúrgico (toggle, ligado por padrão) |
| --- | --- | --- |
| Segunda e sábado | Gozosos | — |
| Terça e sexta | Dolorosos | — |
| Quinta | Luminosos | — |
| Quarta | Gloriosos | — |
| Domingo | Gloriosos | Gozosos no Advento e no Natal; Dolorosos na Quaresma |

**Cálculo dos tempos litúrgicos (offline):**

- Páscoa pelo algoritmo de Computus (Meeus/Jones/Butcher), sem rede.
- Quaresma: da Quarta-feira de Cinzas (Páscoa − 46 dias) até o Sábado Santo.
- Advento: do 4º domingo antes do Natal até 24/12.
- Natal: de 25/12 até o Batismo do Senhor (domingo após 6/1; no Brasil, a Epifania é celebrada no domingo entre 2 e 8/1).
- Exibir no cabeçalho um badge com o dia e o tempo litúrgico (ex.: "Quinta · Advento").

**Devoções do seletor:**

1. Terço do dia (automático)
2. Gozosos, Dolorosos, Gloriosos ou Luminosos (manual)
3. Terço da Divina Misericórdia
4. Terço Livre (contador puro de 1 a N, sem orações)

O Terço de São José fica para a v2, com estrutura própria definida à parte.

**Fonte dos textos:**

- Orações na versão usual da CNBB, fixadas em um único arquivo de dados.
- Mistérios: título, referência bíblica (só a referência, ex.: Lc 1,26-38), meditação breve escrita para o app e fruto espiritual.
- Não copiar trechos longos de traduções bíblicas com direitos autorais.

## Máquina de estados

Cada clique (volume +, toque, fone ou avanço automático) avança exatamente um passo. Um passo é uma oração ou um bloco de orações ditas juntas. O terço vira uma lista linear de passos gerada a partir de um modelo; o estado salvo é só o índice atual.

**Terço mariano: 71 passos**

| Fase | Passos | Conteúdo de cada passo | Feedback ao entrar |
| --- | --- | --- | --- |
| Abertura | 1–3 | Sinal da Cruz · Oferecimento · Creio | longo |
| Contas iniciais | 4–8 | Pai-Nosso · Ave-Maria (Fé) · Ave-Maria (Esperança) · Ave-Maria (Caridade) · Glória | longo no Pai-Nosso, curto nas Ave-Marias |
| Dezena (×5) | 12 por dezena | 1 Anúncio do mistério + Pai-Nosso · 10 Ave-Marias · 1 Glória + Ó meu Jesus | sino + longo duplo no anúncio, curto nas Ave-Marias, longo no Glória |
| Encerramento | 69–71 | Agradecimento (Infinitas graças) · Salve Rainha · Sinal da Cruz | longo |

O terço tem 59 contas físicas; os passos são mais (71) porque o Sinal da Cruz, o Oferecimento, o Creio e o encerramento não têm conta própria.

**Terço da Divina Misericórdia: 63 passos**

| Fase | Passos | Conteúdo |
| --- | --- | --- |
| Abertura | 1–4 | Sinal da Cruz · Pai-Nosso · Ave-Maria · Creio |
| Dezena (×5) | 11 por dezena | 1 "Eterno Pai, eu vos ofereço…" · 10 "Pela sua dolorosa Paixão…" |
| Encerramento | 60–63 | "Deus Santo, Deus Forte…" ×3 · Sinal da Cruz |

**Terço Livre:** contador de 1 a N (padrão 50), sem textos, com vibração longa a cada 10.

**Modelo de dados de um passo:**

```json
{ "fase": "dezena", "dezena": 3, "conta": 4, "oracaoId": "ave_maria", "misterioId": "lum_3", "feedback": "curto" }
```

**Regras:**

- Voltar (volume −, botão ou deslizar) recua um passo e cruza fases sem restrição.
- No primeiro passo, voltar não faz nada; no último, avançar abre a tela de conclusão.
- O índice, a devoção e a data são salvos a cada passo. Ao reabrir, a tela inicial oferece "Continuar de onde parou" por até 24 h.
- Ao concluir: grava no histórico (data, devoção, duração) e atualiza a sequência de dias. Um terço conta para o dia em que foi iniciado.

## Os 3 modos de oração

O modo é escolhido numa folha inferior antes de começar (tela 2) e pode ser trocado durante o terço pelo badge no topo. O padrão fica salvo nos Ajustes.

| Modo | Avançar | Voltar | Tela apagada | Uso típico |
| --- | --- | --- | --- | --- |
| Botões de volume (padrão) | Volume + | Volume − | Sim | Bolso, caminhando, no transporte |
| Toque na tela | Toque em qualquer lugar da área central; botão do fone (play/pause e próxima faixa) | Deslizar para a direita; botão Voltar; faixa anterior no fone | Não (tela fica acesa) | Em casa, olhando as imagens |
| Guiado pelo som | Automático, no ritmo configurado (8 a 40 s por Ave-Maria, padrão 18 s) | Botão anterior; volume − pausa | Sim | Dirigindo, deitado, em família |

**Regras comuns:**

- Em todos os modos o volume +/− e o botão do fone também funcionam, como atalho.
- Durante o terço, as teclas de volume são consumidas pelo app e não mudam o volume do celular. Ao sair do terço, voltam ao normal.
- Debounce de 250 ms entre cliques, para evitar avanço duplo.
- **Modo bolso** (tela 5): fundo preto, texto âmbar mínimo, toques curtos ignorados (evita toques acidentais no bolso); toque longo avança; toque duplo sai. Ativado pelo botão da lua no rodapé.
- **Modo guiado:** com narração ligada, o avanço espera o fim do áudio da oração mais uma pausa de resposta configurável; com narração desligada, usa o tempo fixo. Pausar congela o passo atual.

## Áudio, vibração e funcionamento com a tela apagada

Um serviço em primeiro plano mantém o terço vivo com a tela apagada; uma sessão de mídia nativa recebe os botões de volume e do fone.

**Feedback por passo** (vibração e som ligáveis separadamente):

| Evento | Vibração | Som |
| --- | --- | --- |
| Ave-Maria (conta pequena) | 60 ms | "tic" de madeira, curto e baixo |
| Pai-Nosso, Glória, abertura | 450 ms | — |
| Início de dezena (anúncio do mistério) | 450, pausa 120, 450 ms | Sino suave |
| 5ª Ave-Maria da dezena | 60, pausa 80, 60 ms | — |
| Conclusão do terço | 300, 150, 300, 150, 700 ms | Sino triplo |

**Narração (opcional, modo guiado):**

- Motor de voz do próprio Android (TTS, pt-BR), offline quando a voz está baixada no aparelho. Se não estiver, o app avisa e oferece abrir os ajustes de voz.
- Voz e velocidade configuráveis; frase sendo lida fica destacada no texto (tela 6).
- Evolução futura: áudios gravados por pessoa real, empacotados no app.

**Tela apagada e bloqueio:**

- Foreground service com notificação fixa: "Terço em andamento · 3ª dezena, 4/10", com botões Voltar, Pausar e Avançar.
- MediaSession com metadados do mistério atual e a imagem do mistério como capa (aparece na tela de bloqueio e no carro).
- Captura do volume com a tela apagada via `VolumeProviderCompat` em modo remoto. Com a tela acesa, captura direta das teclas na Activity.
- Pedir ao usuário para isentar o app da otimização de bateria (Ajustes mostra o status: "Rezar com a tela apagada · Permitido").
- WakeLock de tela só nos modos Toque e Guiado com tela acesa.

## Imagens sacras durante a dezena

As imagens do mistério passam na tela durante toda a dezena, não só no anúncio. Cada mistério tem uma galeria de 3 a 5 pinturas clássicas em domínio público, embutidas no APK.

**Comportamento:**

- **Anúncio do mistério (tela 3):** a primeira imagem aparece grande, com as vizinhas visíveis nas bordas; deslizar troca a imagem sem avançar a conta.
- **Ave-Marias (tela 4):** a imagem ocupa o topo (cerca de 1/3 da tela) e troca sozinha com transição suave de 800 ms. Regra: 10 Ave-Marias divididas pelo número de imagens (5 imagens = troca a cada 2 Ave-Marias). Legenda: "Imagem 2 de 5" + pontos de página.
- **Toque na imagem:** abre em tela cheia (modo contemplação), só com o contador por cima; o volume continua avançando. Na legenda da tela cheia: título da obra, artista e ano.
- **Modo guiado (tela 6):** mesma rotação, em miniatura ou em destaque conforme o espaço.
- **Ordem:** a primeira imagem de cada mistério é fixa (a mais representativa); as demais vêm em ordem embaralhada a cada terço.
- **Imagens próprias:** em Ajustes, o usuário adiciona fotos da galeria do celular a qualquer mistério; elas entram na rotação junto com as do app (ou substituem, se ele preferir).
- **Tela de bloqueio:** a imagem atual é a capa da sessão de mídia.
- **Abaixo da imagem:** uma frase curta do Evangelho do mistério, diferente a cada imagem (estilo "rosário bíblico").

**Formato dos arquivos:** WebP, 1080 px no lado maior, cerca de 150 KB cada; 100 imagens somam cerca de 15 MB. Cada imagem tem recorte vertical e horizontal definido por um ponto focal no arquivo de dados.

**Curadoria inicial (3 por mistério).** São obras de artistas mortos há mais de 100 anos, normalmente disponíveis na Wikimedia Commons. Conferir a licença de cada arquivo antes de embutir. Nos Dolorosos, evitar imagens muito gráficas.

| Mistério | Obras sugeridas |
| --- | --- |
| Gozosos 1 · Anunciação | Fra Angelico, Anunciação (San Marco) · Leonardo da Vinci, Anunciação (Uffizi) · Henry O. Tanner, The Annunciation (1898) |
| Gozosos 2 · Visitação | Domenico Ghirlandaio, Visitação (Louvre) · Mariotto Albertinelli, Visitação (Uffizi) · Carl Bloch, Visitação |
| Gozosos 3 · Nascimento | Gerard van Honthorst, Adoração dos Pastores · Giotto, Natividade (Capela Scrovegni) · Botticelli, Natividade Mística |
| Gozosos 4 · Apresentação | Giotto, Apresentação no Templo (Scrovegni) · Andrea Mantegna, Apresentação no Templo · Fra Angelico, Apresentação (San Marco) |
| Gozosos 5 · Encontro no Templo | Heinrich Hofmann, Jesus aos 12 anos no Templo · William Holman Hunt, O Encontro do Salvador no Templo · Giotto, Cristo entre os Doutores (Scrovegni) |
| Luminosos 1 · Batismo | Piero della Francesca, Batismo de Cristo · Verrocchio e Leonardo, Batismo de Cristo (Uffizi) · Giotto, Batismo de Cristo (Scrovegni) |
| Luminosos 2 · Caná | Paolo Veronese, As Bodas de Caná (Louvre) · Giotto, Bodas de Caná (Scrovegni) · Gerard David, Bodas de Caná (Louvre) |
| Luminosos 3 · Anúncio do Reino | Carl Bloch, Sermão da Montanha · Fra Angelico, Sermão da Montanha (San Marco) · James Tissot, The Sermon of the Beatitudes (Brooklyn Museum) |
| Luminosos 4 · Transfiguração | Rafael, A Transfiguração (Pinacoteca Vaticana) · Giovanni Bellini, Transfiguração (Capodimonte) · Fra Angelico, Transfiguração (San Marco) |
| Luminosos 5 · Eucaristia | Juan de Juanes, A Última Ceia (Prado) · Leonardo da Vinci, A Última Ceia · Philippe de Champaigne, A Última Ceia (Louvre) |
| Dolorosos 1 · Agonia no Horto | Carl Bloch, Cristo no Getsêmani · Andrea Mantegna, Agonia no Horto · El Greco, Agonia no Horto |
| Dolorosos 2 · Flagelação | Piero della Francesca, Flagelação (Urbino) · Caravaggio, Flagelação de Cristo (Capodimonte) · William Bouguereau, A Flagelação de Cristo |
| Dolorosos 3 · Coroação de espinhos | Ticiano, Coroação de Espinhos (Louvre) · Caravaggio, Coroação de Espinhos (Viena) · Hieronymus Bosch, Cristo Coroado de Espinhos (National Gallery, Londres) |
| Dolorosos 4 · Cruz às costas | El Greco, Cristo carregando a Cruz · Ticiano, Cristo carregando a Cruz (Prado) · Rafael, Il Spasimo (Prado) |
| Dolorosos 5 · Crucifixão | Diego Velázquez, Cristo Crucificado (Prado) · Fra Angelico, Crucifixão (San Marco) · Giotto, Crucifixão (Scrovegni) |
| Gloriosos 1 · Ressurreição | Piero della Francesca, A Ressurreição · Carl Bloch, A Ressurreição · Fra Angelico, Noli me tangere (San Marco) |
| Gloriosos 2 · Ascensão | Giotto, Ascensão (Scrovegni) · John Singleton Copley, A Ascensão · Garofalo, Ascensão de Cristo |
| Gloriosos 3 · Pentecostes | El Greco, Pentecostes (Prado) · Giotto, Pentecostes (Scrovegni) · Jean Restout, Pentecostes (Louvre) |
| Gloriosos 4 · Assunção | Ticiano, Assunção da Virgem (Frari, Veneza) · Peter Paul Rubens, Assunção da Virgem · Annibale Carracci, Assunção da Virgem |
| Gloriosos 5 · Coroação de Maria | Diego Velázquez, Coroação da Virgem (Prado) · Fra Angelico, Coroação da Virgem (Louvre) · Enguerrand Quarton, Coroação da Virgem |

Para chegar a 5 por mistério, completar com as séries de James Tissot (Brooklyn Museum) e as gravuras de Gustave Doré, ambas em domínio público. A Divina Misericórdia usa a imagem de Jesus Misericordioso na versão de Eugeniusz Kazimirowski (1934), conferindo a licença do arquivo escolhido.

## Design: identidade visual e telas

O protótipo visual das 8 telas está no canvas [Santo Terço — fluxo de telas](https://claude.ai/artifact/78UvZ3yPhgrCZ7YsC1DLD6) e no pacote HTML entregue junto com esta spec. Base de layout: 390 × 844 dp (Android comum), só retrato.

**Tipografia:**

| Uso | Fonte | Tamanhos |
| --- | --- | --- |
| Rótulos sacros em caixa alta ("TERÇO DE HOJE", "AVE-MARIA") | Cinzel 500/600, espaçamento 0,1–0,16 em | 11,5–14 |
| Títulos, mistérios, orações, contador | Cormorant Garamond 500/600, itálico nas meditações | 17–21 texto, 26–36 título, 40–96 contador |
| Controles, legendas, ajustes | Inter 400/500/600 | 11,5–16 |

Fontes embutidas no APK (Google Fonts, licença OFL). Tamanho do texto da oração ajustável em 3 passos (A− / A+).

**Temas (cores em hex):**

| Token | Pergaminho (padrão) | Azul Mariano | Noite (OLED) |
| --- | --- | --- | --- |
| Fundo | #F9F5EB | #0F2340 | #000000 |
| Superfície (cards) | #FFFDF7 | #16305A | #0D0D0D |
| Texto principal | #2C221E | #EAF0F8 | #D4AF37 |
| Texto secundário | #5C4D44 | #A9BDD6 | #A89150 |
| Primária (botão Avançar, conta atual) | #6B1D2F (bordô) | #D4AF37 (ouro) | #D4AF37 |
| Dourado (contas rezadas, ornamentos) | #B8860B | #D4AF37 | #D4AF37 |
| Dourado para texto pequeno | #7A5A06 | #8FB8E0 | #9C8436 |
| Borda | #E4D7B8 | #2F5282 | #5A4B1F |

**Componentes recorrentes:** cantos de 12–20 dp; botões com 56 dp de altura no rodapé e alvos de toque de pelo menos 44 dp; ícones de traço fino (1,8); sem sombras nem gradientes; indicador das 5 dezenas como 5 barras no topo; contas da dezena como 10 segmentos (rezadas em dourado, atual em bordô).

**Telas:**

1. **Início:** badge do dia e do tempo litúrgico; card "Terço de hoje" com medalhão, nome dos mistérios, duração estimada e botão "Começar a rezar"; atalho "Continuar de onde parou" (só se houver progresso); grade com as outras devoções; sequência de dias com os 7 últimos dias. Engrenagem leva aos Ajustes.
2. **Escolha do modo:** folha inferior sobre a tela anterior escurecida; 3 cartões de rádio (Volume, com selo "Recomendado"; Toque; Guiado pelo som); interruptores de vibração e sons; botão "Começar".
3. **Anúncio do mistério:** galeria grande com as imagens vizinhas aparecendo nas bordas e pontos de página; "1º Mistério Luminoso", título, referência bíblica, meditação em itálico, fruto espiritual; Pai-Nosso abaixo.
4. **Ave-Maria:** imagem no topo trocando sozinha (legenda "Imagem 2 de 5"); título do mistério + contador "4 / 10"; 10 segmentos de conta; frase do Evangelho; texto da Ave-Maria.
5. **Modo bolso:** fundo preto, "4 / 10" grande em âmbar, contas pequenas, instruções ("Volume + avança · Volume − volta", "Toque duplo para sair").
6. **Modo guiado:** mostrado no tema Azul Mariano; miniatura do mistério, contador, frase narrada em destaque e o resto esmaecido, barra de tempo da conta, botões anterior/pausar/próximo, painel com ritmo, narração e sino.
7. **Conclusão:** medalhão com cruz, "Terço concluído", mistérios e duração, bênção curta, sequência de dias com o dia de hoje destacado; "Voltar ao início" e "Ver histórico".
8. **Ajustes:** grupos Oração (modo padrão, ritmo do guiado, voz da narração, domingos pelo tempo litúrgico, status da tela apagada), Imagens dos mistérios (imagens por dezena, adicionar da galeria), Sentir as contas (vibração, sons), Aparência (3 temas, tamanho do texto).

**Fluxo:** Início → Escolha do modo → Anúncio do mistério → Ave-Marias (×10) → Glória → próximo Anúncio … → Encerramento → Conclusão. De qualquer tela do terço: lua → Modo bolso; X → confirmação "Sair e guardar o progresso?".

**Telas ainda sem protótipo (seguir o mesmo estilo):** Abertura e Encerramento (mesmo layout do Anúncio, com a imagem de Nossa Senhora), Histórico (calendário mensal com os dias rezados) e Imagem em tela cheia.

## Arquitetura técnica (Flutter, Android)

Flutter estável, Dart 3, um único app Android (minSdk 24, targetSdk 35), sem backend e sem internet.

**Pacotes sugeridos (confirmar versões atuais no pub.dev):**

| Necessidade | Pacote |
| --- | --- |
| Estado | flutter\_riverpod |
| Preferências e progresso | shared\_preferences |
| Histórico de terços | arquivo JSON local (path\_provider) |
| Serviço em primeiro plano, MediaSession, notificação, volume remoto com tela apagada | audio\_service (usar o modo de volume remoto do Android e o callback de ajuste de volume) |
| Sons das contas e sino | just\_audio |
| Narração | flutter\_tts |
| Vibração com padrões | vibration |
| Manter tela acesa | wakelock\_plus |
| Imagens próprias | image\_picker (cópia para a pasta do app) |
| Isenção de bateria e notificações | permission\_handler |

**Código nativo (Kotlin, pequeno):** canal de plataforma na `MainActivity` que intercepta `KEYCODE_VOLUME_UP` e `KEYCODE_VOLUME_DOWN` enquanto o terço está ativo e com a tela acesa, devolvendo `true` para o sistema não mudar o volume.

**Permissões no manifesto:** `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_MEDIA_PLAYBACK`, `POST_NOTIFICATIONS`, `VIBRATE`, `WAKE_LOCK`, `REQUEST_IGNORE_BATTERY_OPTIMIZATIONS`. Sem `INTERNET`.

**Estrutura de pastas:**

```
lib/
  main.dart
  data/        # carregamento dos JSON, modelos (Oracao, Misterio, Passo, Imagem)
  engine/      # gerador de passos, máquina de estados, calendário litúrgico (Computus)
  hardware/    # audio_service handler, canal do volume, vibração, sons, TTS
  ui/screens/  # inicio, escolha_modo, misterio, ave_maria, bolso, guiado, conclusao, ajustes, historico
  ui/widgets/  # galeria, contas, indicador de dezenas, rodapé de controles
  theme/       # 3 temas como ThemeData + extensão de cores
assets/
  data/oracoes.json  misterios.json  imagens.json
  images/misterios/<id>/01.webp …
  sounds/tic.ogg  sino.ogg  sino_triplo.ogg
  fonts/
android/app/src/main/kotlin/.../MainActivity.kt
.github/workflows/build-apk.yml
```

**Arquivos de dados:** `oracoes.json` (id, título, texto); `misterios.json` (id, grupo, número, título, referência, meditação, fruto, frases do Evangelho); `imagens.json` (misterioId, arquivo, obra, artista, ano, ponto focal, licença).

**Build (GitHub Actions):** a cada push no ramo principal, instalar o Flutter estável, rodar `flutter test` e `flutter build apk --release`, e publicar o APK como artefato do workflow e como release com tag. Assinatura com keystore guardada nos segredos do repositório; sem keystore, gerar com a chave de debug para testes.

## Limitações conhecidas e roadmap

**Limitações:**

- **Volume com a tela apagada:** funciona na maioria dos aparelhos, mas fabricantes com economia de bateria agressiva (Xiaomi, alguns Samsung) podem matar o serviço. Mitigação: pedir isenção de bateria e mostrar instruções específicas por fabricante em Ajustes.
- **Narração offline:** depende de a voz pt-BR estar instalada no motor de voz do aparelho.
- **iPhone:** a Apple não permite capturar os botões de volume. Uma versão iOS ficaria com toque, fone, tela de bloqueio e modo guiado.

**Roadmap:**

| Versão | Conteúdo |
| --- | --- |
| v1 (MVP) | Terço mariano e Divina Misericórdia, 3 modos, galeria com 3 imagens por mistério, 3 temas, histórico e sequência de dias |
| v1.1 | 5 imagens por mistério, imagens próprias, tela de histórico com calendário |
| v2 | Terço de São José, Ladainha opcional, áudios gravados, lembrete diário, publicação na Play Store |

## Critérios de aceite do MVP

O MVP está pronto quando um APK instalado num Android real cumpre todos os itens abaixo.

- [ ] Ao abrir numa quinta-feira, a tela inicial sugere os Mistérios Luminosos; num domingo do Advento, com o ajuste ligado, sugere os Gozosos.
- [ ] O terço mariano completo tem 71 passos e a Divina Misericórdia 63, na ordem desta spec, com todos os textos em português.
- [ ] Com a tela apagada e o celular no bolso, volume + avança e volume − volta, sem mudar o volume do sistema.
- [ ] Cada Ave-Maria vibra curto e cada início de dezena vibra longo duplo e toca o sino, também com a tela apagada.
- [ ] No modo guiado com narração, o terço inteiro corre sozinho do Sinal da Cruz à Salve Rainha.
- [ ] Durante cada dezena, as imagens do mistério trocam sozinhas conforme a regra da galeria; tocar abre em tela cheia.
- [ ] A tela de bloqueio e a notificação mostram o mistério atual, a posição (ex.: 3ª dezena, 4/10) e a imagem.
- [ ] Fechar o app na 3ª dezena e reabrir oferece continuar exatamente do mesmo passo.
- [ ] Ao concluir, o terço entra no histórico e a sequência de dias aumenta.
- [ ] Os 3 temas e o tamanho do texto mudam o app inteiro.
- [ ] O app funciona em modo avião do início ao fim.
- [ ] O GitHub Actions gera o APK a cada push.
