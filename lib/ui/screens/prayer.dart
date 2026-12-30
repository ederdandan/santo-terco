import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/galeria.dart';
import '../../data/repository.dart';
import '../../data/models.dart' show Passo;
import '../../engine/terco.dart';
import '../../hardware/feedback.dart';
import '../../main.dart' show aplicarWakeLock;
import '../../theme/theme.dart';
import '../../tv/tv_receptor.dart';
import '../widgets/common.dart';
import 'modo_tv.dart';

/// Tela do terço: cobre Abertura, Anúncio do mistério, Ave-Maria,
/// Encerramento, Divina Misericórdia, Terço Livre, Modo bolso e Modo guiado.
class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});
  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _controller = TercoController.instance;
  Timer? _ticker; // atualiza a barra do modo guiado
  bool _saindo = false; // saída legítima: libera o PopScope
  bool _dialogoSairAberto = false; // Voltar repetido não empilha diálogos

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChange);
    _controller.onConcluir = _irConclusao;
    GaleriaStore.instance.load();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _controller.modo == ModoOracao.guiado) setState(() {});
    });
  }

  @override
  void dispose() {
    if (_controller.tv) {
      _controller.tv = false;
      _restaurarOrientacao();
    }
    _ticker?.cancel();
    _controller.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
    aplicarWakeLock();
    _precacheProximaImagem();
  }

  /// Pré-carrega a pintura da próxima Ave-Maria (decodificada no tamanho
  /// da tela) para a troca a cada conta não piscar (v1.2.0).
  void _precacheProximaImagem() {
    if (!mounted || !_controller.ativo || _controller.passos.isEmpty) return;
    final passo = _controller.passoAtual;
    final mid = passo.misterioId;
    if (mid == null || passo.conta <= 0) return;
    final lista = Repository.instance.imagensDe(mid);
    if (lista.length < 2) return;
    final ordem =
        _controller.ordemImagens[mid] ?? List.generate(lista.length, (i) => i);
    final pos = _controller.indiceImagemAtual() + 1;
    if (pos >= ordem.length) return;
    final proxima = lista[ordem[pos].clamp(0, lista.length - 1)];
    final largura =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(600, _controller.tv ? 1600 : 1200);
    precacheImage(
      ResizeImage(AssetImage('assets/${proxima.arquivo}'), width: largura),
      context,
    );
  }

  /// Modo TV: horizontal, tela cheia imersiva, tela acesa. Ao sair,
  /// volta para vertical e restaura as barras do sistema — sempre.
  Future<void> _entrarModoTv() async {
    setState(() => _controller.tv = true);
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      await SystemChrome.setEnabledSystemUIMode(
        SystemUiMode.immersiveSticky,
      );
    } catch (_) {}
    await aplicarWakeLock();
  }

  Future<void> _sairModoTv() async {
    if (!_controller.tv) return;
    setState(() => _controller.tv = false);
    await _restaurarOrientacao();
    await aplicarWakeLock();
  }

  Future<void> _restaurarOrientacao() async {
    try {
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
      ]);
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    } catch (_) {}
  }

  /// Folha da TV: conectar ao receptor (tela do celular pode apagar)
  /// ou apresentar neste celular para espelhar (Modo TV v1.3.0).
  Future<void> _opcoesTv() async {
    final escolha = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.cast_connected),
              title: Text(
                TvReceptor.instance.conectado
                    ? 'TV conectada · código ${TvReceptor.instance.codigo}'
                    : 'Conectar à TV',
              ),
              subtitle: const Text(
                'A TV apresenta sozinha; a tela do celular pode apagar',
              ),
              onTap: () => Navigator.pop(ctx, 'receptor'),
            ),
            ListTile(
              leading: const Icon(Icons.tv),
              title: const Text('Apresentar neste celular'),
              subtitle: const Text(
                'Tela cheia horizontal para espelhar na TV',
              ),
              onTap: () => Navigator.pop(ctx, 'espelhar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (escolha == 'receptor') {
      await Navigator.pushNamed(context, '/conectar-tv');
      if (mounted) setState(() {});
    } else if (escolha == 'espelhar') {
      await _entrarModoTv();
    }
  }

  void _irConclusao() {
    TvReceptor.instance.enviarConclusao();
    if (_controller.tv) {
      _controller.tv = false;
      _restaurarOrientacao();
    }
    FeedbackService.instance.tocarSinoTriplo();
    VolumeCanal.setAtivo(false);
    aplicarWakeLock();
    if (mounted) {
      setState(() => _saindo = true);
      Navigator.pushReplacementNamed(context, '/conclusao');
    }
  }

  Future<void> _sair() async {
    if (_dialogoSairAberto || _saindo) return;
    _dialogoSairAberto = true;
    final nav = Navigator.of(context);
    final escolha = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair da oração?'),
        content: const Text(
          'Você pode sair e continuar depois de onde parou — o progresso '
          'fica guardado. Encerrar sem concluir apaga o progresso.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'continuar'),
            child: const Text('Continuar rezando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'encerrar'),
            child: const Text('Encerrar sem concluir'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'guardar'),
            child: const Text('Sair e guardar'),
          ),
        ],
      ),
    );
    _dialogoSairAberto = false;
    if (escolha == 'guardar') {
      await _controller.sairESalvar();
      // Liberar volume/wake lock sem bloquear a saída da tela.
      VolumeCanal.setAtivo(false);
      aplicarWakeLock();
      _fecharTela(nav);
    } else if (escolha == 'encerrar') {
      if (!mounted) return;
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Encerrar sem concluir?'),
          content: const Text(
            'O progresso desta oração será apagado e não entrará no '
            'histórico. Tem certeza?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Não'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Sim, encerrar'),
            ),
          ],
        ),
      );
      if (confirmar == true) {
        await _controller.encerrarSemConcluir();
        VolumeCanal.setAtivo(false);
        aplicarWakeLock();
        _fecharTela(nav);
      }
    }
  }

  void _trocarModo() async {
    final modos = ModoOracao.values;
    final escolhido = await showModalBottomSheet<ModoOracao>(
      context: context,
      builder: (ctx) {
        final cores = coresDe(ctx);
        return Material(
          color: cores.superficie,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final m in modos)
                ListTile(
                  title: Text(nomeModo(m)),
                  trailing: m == _controller.modo
                      ? Icon(Icons.check, color: cores.primaria)
                      : null,
                  onTap: () => Navigator.pop(ctx, m),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (escolhido != null) {
      // trocarModo agenda/cancela o timer do guiado de verdade.
      setState(() => _controller.trocarModo(escolhido));
      aplicarWakeLock();
    }
  }

  /// Sai de verdade (guardar/encerrar): libera o PopScope e faz pop.
  void _fecharTela(NavigatorState nav) {
    if (!mounted) return;
    setState(() => _saindo = true);
    // Pop no próximo frame, já com canPop=true aplicado.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) nav.pop();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  /// Botão Voltar do Android: nunca pop direto (deixava sessão de
  /// mídia/volume/wake lock zumbis). Abre o mesmo diálogo do X.
  Widget _comVoltar(Widget tela, {VoidCallback? aoVoltar}) {
    return PopScope(
      canPop: _saindo,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) (aoVoltar ?? _sair)();
      },
      child: tela,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final c = _controller;
    if (!c.ativo || c.passos.isEmpty) {
      // PopScope também aqui: sairESalvar desativa antes do pop, e sem
      // o PopScope na árvore o canPop=true da saída não se aplica.
      return _comVoltar(
        Scaffold(
          body: Center(
            child: Text(
              'Nenhum terço em andamento.',
              style: TextStyle(color: cores.texto),
            ),
          ),
        ),
      );
    }
    if (c.tv) {
      return _comVoltar(ModoTvView(onSair: _sairModoTv), aoVoltar: _sairModoTv);
    }
    if (c.bolso) return _comVoltar(_buildBolso(cores));
    final passo = c.passoAtual;
    final repo = Repository.instance;
    final oracao = repo.oracoes[passo.oracaoId];
    final misterio = passo.misterioId == null
        ? null
        : repo.misterioPorId(passo.misterioId!);
    final ehGuiado = c.modo == ModoOracao.guiado;

    return _comVoltar(Scaffold(
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (c.modo == ModoOracao.toque) c.avancar();
          },
          onHorizontalDragEnd: (d) {
            if (d.primaryVelocity != null && d.primaryVelocity! > 0) {
              c.voltar();
            }
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _topo(cores, misterio),
                const SizedBox(height: 12),
                BarrasProgresso(
                  total: passo.totalSecoes,
                  atual: passo.secao,
                  cores: cores,
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (c.aguardandoTransicao)
                          _conteudoTransicao(cores)
                        else if (ehGuiado)
                          _conteudoGuiado(cores, passo, misterio, oracao)
                        else if (passo.fase == 'dezena' &&
                            passo.oracaoId == 'pai_nosso' &&
                            misterio != null)
                          _conteudoAnuncio(cores, passo, misterio)
                        else if (passo.fase == 'dezena' &&
                            passo.conta > 0 &&
                            misterio != null)
                          _conteudoAveMaria(cores, passo, misterio, oracao)
                        else
                          _conteudoOracao(cores, passo, misterio, oracao),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (ehGuiado)
                  _controlesGuiado(cores)
                else
                  RodapeTerco(
                    cores: cores,
                    onVoltar: () => c.voltar(),
                    onAvancar: () => c.avancar(),
                    onBolso: () => setState(() => c.bolso = true),
                    ultimoPasso: c.noUltimo,
                  ),
              ],
            ),
          ),
        ),
      ),
    ));
  }

  Widget _topo(AppCores cores, misterio) {
    final c = _controller;
    final titulo = c.tipo == TipoTerco.mariano
        ? 'MISTÉRIOS ${nomeGrupoPt(c.grupo).toUpperCase()}'
        : nomeDevocao(c.tipo, c.grupo).toUpperCase();
    return Row(
      children: [
        IconButton(
          icon: const Icon(Icons.close),
          onPressed: _sair,
          tooltip: 'Sair',
        ),
        Expanded(
          child: Text(
            titulo,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        IconButton(
          icon: Icon(
            TvReceptor.instance.conectado ? Icons.cast_connected : Icons.tv,
          ),
          onPressed: _opcoesTv,
          tooltip: 'Televisão',
        ),
        BadgeModo(
          texto: nomeModo(c.modo),
          cores: cores,
          onTap: _trocarModo,
          icone: switch (c.modo) {
            ModoOracao.volume => Icons.volume_up,
            ModoOracao.toque => Icons.touch_app,
            ModoOracao.guiado => Icons.music_note,
          },
        ),
      ],
    );
  }

  /// Anúncio do mistério (tela 3): galeria grande + meditação + Pai-Nosso.
  Widget _conteudoAnuncio(AppCores cores, passo, misterio) {
    final repo = Repository.instance;
    final imagens = repo.imagensDe(misterio.id);
    final ordem =
        _controller.ordemImagens[misterio.id] ??
        List.generate(imagens.length, (i) => i);
    final paiNosso = repo.oracoes['pai_nosso'];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (Settings.instance.mostrarPinturas)
          SizedBox(
          height: 300,
          child: PageView.builder(
            itemCount: imagens.isEmpty ? 1 : imagens.length,
            itemBuilder: (ctx, i) {
              final im = imagens.isEmpty
                  ? null
                  : imagens[ordem[i.clamp(0, ordem.length - 1)]];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: ImagemMisterio(
                  imagem: im,
                  tituloObra: misterio.titulo,
                  indiceImagem: i,
                  totalImagens: imagens.isEmpty ? 1 : imagens.length,
                  cores: cores,
                  altura: 300,
                  onTap: () => Navigator.pushNamed(context, '/imagem'),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Text(
          '${misterio.numero}º MISTÉRIO ${nomeGrupoPt(misterio.grupo).toUpperCase()}',
          style: Theme.of(context).textTheme.labelLarge,
        ),
        const SizedBox(height: 4),
        Text(
          misterio.titulo,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(
          misterio.referencia,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 14,
            color: cores.textoSecundario,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          misterio.meditacao,
          style: Theme.of(
            context,
          ).textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
        ),
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            style: Theme.of(context).textTheme.bodyMedium,
            children: [
              TextSpan(
                text: 'Fruto: ',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: cores.texto,
                ),
              ),
              TextSpan(text: misterio.fruto),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Ponto de Montfort do Pai-Nosso da dezena (a TV e o site já
        // mostravam; o app pulava justamente no anúncio).
        _cartaoMeditacao(cores, passo),
        if (Settings.instance.meditacaoMontfort &&
            Repository.instance.meditacaoPara(passo, _controller.tipo) != null)
          const SizedBox(height: 16),
        Text('PAI-NOSSO', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 6),
        Text(
          paiNosso?.texto ?? '',
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ],
    );
  }

  /// Ave-Maria (tela 4): imagem no topo + contador + frase + texto.
  /// Cartão dourado com o ponto de meditação da conta (Montfort).
  /// Nos Luminosos, observação visível: criado por IA, não é de Montfort.
  Widget _cartaoMeditacao(AppCores cores, Passo passo, {bool grande = false}) {
    if (!Settings.instance.meditacaoMontfort) return const SizedBox.shrink();
    final med = Repository.instance.meditacaoPara(passo, _controller.tipo);
    if (med == null) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(grande ? 24 : 16),
      decoration: BoxDecoration(
        color: cores.superficie,
        border: Border.all(color: const Color(0xFFB8860B), width: 1.4),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: grande
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          Text(
            med.ia
                ? 'MEDITAÇÃO · ${med.rotulo.toUpperCase()} · CRIADA POR IA'
                : 'MEDITAÇÃO DE MONTFORT · ${med.rotulo.toUpperCase()}',
            textAlign: grande ? TextAlign.center : TextAlign.start,
            style: const TextStyle(
              fontFamily: 'Cinzel',
              fontSize: 12,
              letterSpacing: 1.8,
              color: Color(0xFF7A5A06),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '“${med.texto}”',
            textAlign: grande ? TextAlign.center : TextAlign.start,
            style: TextStyle(
              fontFamily: 'Cormorant Garamond',
              fontSize: grande ? 30 : 21,
              fontWeight: FontWeight.w600,
              height: 1.25,
              color: cores.texto,
            ),
          ),
          if (med.ia) ...[
            const SizedBox(height: 8),
            Text(
              'O texto original de Montfort não contém os Mistérios '
              'Luminosos (2002); este ponto foi criado por IA para o app.',
              textAlign: grande ? TextAlign.center : TextAlign.start,
              style: TextStyle(fontSize: 12.5, color: cores.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }

  /// "Minhas imagens na oração": na conta 5 de cada dezena, uma imagem
  /// do usuário entra na rotação no lugar da pintura (girando entre as
  /// dele a cada dezena). Null quando desligado ou sem imagens dele.
  ImagemUsuario? _minhaImagemDaConta(Passo passo) {
    if (!Settings.instance.mostrarPinturas ||
        !Settings.instance.incluirMinhasImagens ||
        passo.conta != 5) {
      return null;
    }
    final minhas = GaleriaStore.instance.minhas;
    if (minhas.isEmpty) return null;
    final dezena = passo.dezena > 0 ? passo.dezena : passo.secao;
    return minhas[(dezena - 1).clamp(0, 999) % minhas.length];
  }

  Widget _imagemDoUsuario(ImagemUsuario minha, {double altura = 250}) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.file(
        File(minha.caminho),
        height: altura,
        width: double.infinity,
        fit: BoxFit.cover,
        cacheWidth: 900,
        errorBuilder: (_, _, _) => SizedBox(height: altura),
      ),
    );
  }

  Widget _conteudoAveMaria(AppCores cores, passo, misterio, oracao) {
    final repo = Repository.instance;
    final imagens = repo.imagensDe(misterio.id);
    final img = _controller.imagemAtual();
    final idxImg = _controller.indiceImagemAtual();
    final frase = misterio.frases.isEmpty
        ? ''
        : misterio.frases[idxImg % misterio.frases.length];
    final comPintura = Settings.instance.mostrarPinturas;
    final minha = _minhaImagemDaConta(passo);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (minha != null) ...[
          _imagemDoUsuario(minha),
          const SizedBox(height: 16),
        ] else if (comPintura) ...[
          ImagemMisterio(
            imagem: img,
            tituloObra: misterio.titulo,
            indiceImagem: idxImg,
            totalImagens: imagens.isEmpty ? 1 : imagens.length,
            cores: cores,
            altura: 250,
            onTap: () => Navigator.pushNamed(context, '/imagem'),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${passo.dezena}ª dezena · Ave-Maria',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  Text(
                    misterio.titulo,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ],
              ),
            ),
            RichText(
              text: TextSpan(
                style: TextStyle(
                  fontFamily: 'Cormorant Garamond',
                  color: cores.texto,
                ),
                children: [
                  TextSpan(
                    text: '${passo.conta}',
                    style: const TextStyle(
                      fontSize: 56,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  TextSpan(
                    text: ' / ${passo.totalContas}',
                    style: TextStyle(
                      fontSize: 28,
                      color: cores.textoSecundario,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SegmentosContas(
          contaAtual: passo.conta,
          totalContas: passo.totalContas,
          cores: cores,
        ),
        const SizedBox(height: 12),
        _cartaoMeditacao(cores, passo, grande: !comPintura),
        if (Settings.instance.meditacaoMontfort) const SizedBox(height: 12),
        if (frase.isNotEmpty)
          Text(
            '“$frase” · ${misterio.referencia}',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              fontStyle: FontStyle.italic,
              color: cores.primaria,
            ),
          ),
        const SizedBox(height: 12),
        Text(oracao?.texto ?? '', style: Theme.of(context).textTheme.bodyLarge),
      ],
    );
  }

  /// Abertura, contas iniciais, Glória, encerramento, Misericórdia, Livre.
  Widget _conteudoOracao(AppCores cores, passo, misterio, oracao) {
    final c = _controller;
    String titulo = oracao?.titulo ?? '';
    if (passo.tituloExtra != null) titulo = passo.tituloExtra!;
    if (c.tipo == TipoTerco.livre) {
      titulo = 'Terço Livre';
    }
    String texto = oracao?.texto ?? '';
    if (c.tipo == TipoTerco.livre) {
      texto = '';
    }
    final extras = passo.oracoesExtras
        .map((id) => Repository.instance.oracoes[id])
        .whereType()
        .toList();
    final imgDevocao =
        (misterio == null && passo.misterioId != null && passo.secao > 0)
        ? c.imagemAtual()
        : null;
    final minha = _minhaImagemDaConta(passo);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (minha != null) ...[
          _imagemDoUsuario(minha),
          const SizedBox(height: 16),
        ] else if (imgDevocao != null && Settings.instance.mostrarPinturas) ...[
          ImagemMisterio(
            imagem: imgDevocao,
            tituloObra: nomeDevocao(c.tipo, c.grupo),
            indiceImagem:
                (passo.secao - 1) %
                Repository.instance.imagensDe(passo.misterioId!).length,
            totalImagens: Repository.instance
                .imagensDe(passo.misterioId!)
                .length,
            cores: cores,
            altura: 250,
            onTap: () => Navigator.pushNamed(context, '/imagem'),
          ),
          const SizedBox(height: 16),
        ],
        if (misterio != null) ...[
          Text(
            '${passo.dezena}ª dezena · ${misterio.titulo}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
        ] else if (passo.secao > 0 && passo.totalSecoes > 0) ...[
          Text(
            '${passo.secao} de ${passo.totalSecoes}'
            '${passo.conta > 0 ? ' · conta ${passo.conta} de ${passo.totalContas}' : ''}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
        ],
        if (c.tipo == TipoTerco.livre) ...[
          Center(
            child: Text(
              '${c.indice + 1}',
              style: Theme.of(context).textTheme.displayLarge,
            ),
          ),
          Center(
            child: Text(
              'de ${c.tercoLivreTotal}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
          const SizedBox(height: 16),
          SegmentosContas(
            contaAtual: passo.conta,
            totalContas: passo.totalContas,
            cores: cores,
          ),
          const SizedBox(height: 16),
          const Center(
            child: Text(
              'Reze a sua oração em silêncio e avance.',
              textAlign: TextAlign.center,
            ),
          ),
        ] else ...[
          Text(
            titulo.toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 12),
          _cartaoMeditacao(
            cores,
            passo,
            grande: !Settings.instance.mostrarPinturas,
          ),
          if (Settings.instance.meditacaoMontfort &&
              Repository.instance.meditacaoPara(passo, c.tipo) != null)
            const SizedBox(height: 12),
          Text(texto, style: Theme.of(context).textTheme.bodyLarge),
          if (passo.conta > 0) ...[
            const SizedBox(height: 16),
            SegmentosContas(
              contaAtual: passo.conta,
              totalContas: passo.totalContas,
              cores: cores,
            ),
          ],
          for (final e in extras) ...[
            const SizedBox(height: 16),
            Text(
              e.titulo.toUpperCase(),
              style: Theme.of(context).textTheme.labelLarge,
            ),
            const SizedBox(height: 6),
            Text(e.texto, style: Theme.of(context).textTheme.bodyLarge),
          ],
        ],
        if (passo.fase == 'abertura' || passo.fase == 'encerramento') ...[
          const SizedBox(height: 24),
          Center(child: Medalhao(tamanho: 96, cores: cores)),
          const SizedBox(height: 12),
          Center(
            child: Text(
              passo.fase == 'abertura'
                  ? 'Em nome do Pai e do Filho e do Espírito Santo.'
                  : 'Que a Virgem Maria leve suas intenções ao coração de seu Filho.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ],
    );
  }

  /// Pausa entre terços do Rosário completo: anuncia o próximo conjunto
  /// e espera o avanço (Volume+/toque). Nunca avança sozinho.
  Widget _conteudoTransicao(AppCores cores) {
    final c = _controller;
    final proximo = c.proximoGrupoTransicao;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 24),
        Center(child: Medalhao(tamanho: 96, cores: cores)),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'PAUSA ENTRE OS TERÇOS',
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            proximo == null
                ? 'Respire um pouco.'
                : 'A seguir: Mistérios ${nomeGrupoPt(proximo)}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'Descanse o tempo que quiser. Quando estiver pronto, avance '
            'com Volume + ou toque em Avançar. Se sair agora, continua '
            'daqui depois.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ),
      ],
    );
  }

  /// Modo guiado (tela 6).
  Widget _conteudoGuiado(AppCores cores, passo, misterio, oracao) {
    final c = _controller;
    final total = Settings.instance.ritmoSegundos;
    final resto = c.tempoRestantePasso.inSeconds;
    final decorrido = (total - resto).clamp(0, total);
    final texto = oracao?.texto ?? '';
    final partes = texto.split('. ');
    final destaque = partes.isNotEmpty ? '${partes.first}.' : texto;
    final restoTexto = partes.length > 1 ? partes.sublist(1).join('. ') : '';
    final minha = _minhaImagemDaConta(passo);
    final imgGuiado = Settings.instance.mostrarPinturas
        ? c.imagemAtual()
        : null;
    final ehAnuncio =
        misterio != null &&
        passo.fase == 'dezena' &&
        passo.oracaoId == 'pai_nosso';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Pintura também no guiado (uma por Ave-Maria, como nos outros
        // modos); na conta 5 entra a imagem do usuário, se ligado.
        if (minha != null) ...[
          _imagemDoUsuario(minha, altura: 220),
          const SizedBox(height: 16),
        ] else if (imgGuiado != null) ...[
          ImagemMisterio(
            imagem: imgGuiado,
            tituloObra: misterio?.titulo ?? nomeDevocao(c.tipo, c.grupo),
            indiceImagem: c.indiceImagemAtual(),
            totalImagens: passo.misterioId == null
                ? 1
                : Repository.instance.imagensDe(passo.misterioId!).length,
            cores: cores,
            altura: 220,
            onTap: () => Navigator.pushNamed(context, '/imagem'),
          ),
          const SizedBox(height: 16),
        ],
        if (misterio != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: Container(
                      width: 56,
                      height: 56,
                      color: cores.fundo,
                      child: Icon(
                        Icons.church_outlined,
                        color: cores.dourado,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${passo.dezena}ª dezena',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        Text(
                          misterio.titulo,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        // Anúncio do mistério no guiado: meditação e fruto, como no
        // anúncio dos outros modos.
        if (ehAnuncio) ...[
          const SizedBox(height: 12),
          Text(
            misterio.meditacao,
            style: Theme.of(
              context,
            ).textTheme.bodyLarge?.copyWith(fontStyle: FontStyle.italic),
          ),
          const SizedBox(height: 8),
          RichText(
            text: TextSpan(
              style: Theme.of(context).textTheme.bodyMedium,
              children: [
                TextSpan(
                  text: 'Fruto: ',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: cores.texto,
                  ),
                ),
                TextSpan(text: misterio.fruto),
              ],
            ),
          ),
        ],
        const SizedBox(height: 24),
        Center(
          child: RichText(
            text: TextSpan(
              style: TextStyle(
                fontFamily: 'Cormorant Garamond',
                color: cores.texto,
              ),
              children: [
                TextSpan(
                  text: '${passo.conta > 0 ? passo.conta : c.indice + 1}',
                  style: const TextStyle(
                    fontSize: 72,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (passo.conta > 0)
                  TextSpan(
                    text: ' / ${passo.totalContas}',
                    style: TextStyle(
                      fontSize: 32,
                      color: cores.textoSecundario,
                    ),
                  ),
              ],
            ),
          ),
        ),
        Center(
          child: Text(
            (oracao?.titulo ?? '').toUpperCase(),
            style: Theme.of(context).textTheme.labelLarge,
          ),
        ),
        const SizedBox(height: 16),
        _cartaoMeditacao(cores, passo, grande: true),
        if (Settings.instance.meditacaoMontfort &&
            Repository.instance.meditacaoPara(passo, c.tipo) != null)
          const SizedBox(height: 16),
        if (texto.isNotEmpty) ...[
          Text(
            destaque,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 8),
          Text(
            restoTexto,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: cores.textoSecundario.withValues(alpha: 0.55),
            ),
          ),
        ],
        const SizedBox(height: 24),
        LinearProgressIndicator(
          value: total == 0 ? 0 : decorrido / total,
          backgroundColor: cores.borda,
          valueColor: AlwaysStoppedAnimation<Color>(cores.dourado),
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _formatar(decorrido),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              _formatar(total),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }

  String _formatar(int s) => '0:${s.toString().padLeft(2, '0')}';

  Widget _controlesGuiado(AppCores cores) {
    final c = _controller;
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _botaoRedondo(cores, Icons.skip_previous, () => c.voltar()),
            const SizedBox(width: 24),
            SizedBox(
              width: 76,
              height: 76,
              child: ElevatedButton(
                onPressed: () {
                  if (c.pausado) {
                    c.retomarGuiado();
                  } else {
                    c.pausarGuiado();
                  }
                  setState(() {});
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: cores.dourado,
                  foregroundColor: cores.fundo,
                  padding: EdgeInsets.zero,
                  shape: const CircleBorder(),
                ),
                child: Icon(
                  c.pausado ? Icons.play_arrow : Icons.pause,
                  size: 36,
                ),
              ),
            ),
            const SizedBox(width: 24),
            _botaoRedondo(cores, Icons.skip_next, () => c.avancar()),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                Row(
                  children: [
                    const Text('Ritmo'),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Slider(
                        value: Settings.instance.ritmoSegundos.toDouble(),
                        min: 8,
                        max: 40,
                        divisions: 32,
                        label: '${Settings.instance.ritmoSegundos} s / conta',
                        onChanged: (v) => Settings.instance.update(
                          () => Settings.instance.ritmoSegundos = v.round(),
                        ),
                      ),
                    ),
                    Text(
                      '${Settings.instance.ritmoSegundos}s',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                SwitchListTile(
                  title: const Text('Narração das orações'),
                  value: Settings.instance.narracao,
                  onChanged: (v) => Settings.instance.update(
                    () => Settings.instance.narracao = v,
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  title: const Text('Sino na troca de dezena'),
                  value: Settings.instance.sons,
                  onChanged: (v) => Settings.instance.update(
                    () => Settings.instance.sons = v,
                  ),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _botaoRedondo(AppCores cores, IconData icone, VoidCallback onTap) {
    return SizedBox(
      width: 56,
      height: 56,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          side: BorderSide(color: cores.borda),
          shape: const CircleBorder(),
        ),
        child: Icon(icone, color: cores.texto),
      ),
    );
  }

  /// Modo bolso (tela 5): fundo preto, âmbar, toque longo avança.
  Widget _buildBolso(AppCores cores) {
    final c = _controller;
    final passo = c.passoAtual;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onLongPress: () => c.avancar(),
          onDoubleTap: () => setState(() => c.bolso = false),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'MODO BOLSO',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Cinzel',
                    fontSize: 13,
                    letterSpacing: 1.6,
                    color: Color(0xFFD4AF37),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  passo.dezena > 0
                      ? '${passo.dezena}ª dezena · ${Repository.instance.misterioPorId(passo.misterioId ?? '')?.titulo ?? ''}'
                      : nomeDevocao(c.tipo, c.grupo),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 15,
                    color: Color(0xFFA89150),
                  ),
                ),
                const Spacer(),
                Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      c.aguardandoTransicao
                          ? 'Pausa'
                          : passo.conta > 0
                          ? '${passo.conta} / ${passo.totalContas}'
                          : 'Passo ${c.indice + 1} de ${c.totalPassos}',
                      maxLines: 1,
                      style: const TextStyle(
                        fontFamily: 'Cormorant Garamond',
                        fontSize: 96,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFD4AF37),
                      ),
                    ),
                  ),
                ),
                if (passo.conta > 0) ...[
                  const SizedBox(height: 8),
                  Center(
                    child: Text(
                      (Repository.instance.oracoes[passo.oracaoId]?.titulo ??
                              'CONTA')
                          .toUpperCase(),
                      style: TextStyle(
                        fontFamily: 'Cinzel',
                        fontSize: 13,
                        letterSpacing: 1.6,
                        color: Color(0xFFA89150),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SegmentosContas(
                    contaAtual: passo.conta,
                    totalContas: passo.totalContas,
                    cores: noite,
                  ),
                ],
                const Spacer(),
                const Text(
                  'Volume + avança · Volume − volta',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: Color(0xFFA89150),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Toque longo na tela também avança',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: Color(0xFFA89150),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Toque duplo para sair',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 14,
                    color: Color(0xFFA89150),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
