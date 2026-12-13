import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../engine/terco.dart';
import '../../theme/theme.dart';
import '../widgets/common.dart';

/// Modo TV (v1.3.0): apresentação em tela cheia horizontal para espelhar
/// o celular numa TV. A pintura ocupa a tela inteira e troca junto com
/// cada conta avançada (a rotação de 1 imagem por Ave-Maria já existente),
/// com o mistério, o contador da conta e a obra legíveis de longe.
///
/// Toque na metade direita avança, na esquerda volta. Os controles
/// (sair, voltar/avançar, pausa do guiado) aparecem ao tocar e somem
/// sozinhos depois de alguns segundos para não poluir a apresentação.
class ModoTvView extends StatefulWidget {
  final VoidCallback onSair;
  const ModoTvView({super.key, required this.onSair});

  @override
  State<ModoTvView> createState() => _ModoTvViewState();
}

class _ModoTvViewState extends State<ModoTvView> {
  final _controller = TercoController.instance;
  bool _controlesVisiveis = true;
  Timer? _esconder;

  @override
  void initState() {
    super.initState();
    _agendarEsconder();
  }

  @override
  void dispose() {
    _esconder?.cancel();
    super.dispose();
  }

  void _agendarEsconder() {
    _esconder?.cancel();
    _esconder = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _controlesVisiveis = false);
    });
  }

  void _mostrarControles() {
    if (!_controlesVisiveis) setState(() => _controlesVisiveis = true);
    _agendarEsconder();
  }

  void _tocar(TapUpDetails d, double largura) {
    _mostrarControles();
    if (d.localPosition.dx >= largura / 2) {
      _controller.avancar();
    } else {
      _controller.voltar();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final c = _controller;
    final passo = c.passoAtual;
    final repo = Repository.instance;
    final misterio = passo.misterioId == null
        ? null
        : repo.misterioPorId(passo.misterioId!);
    final imagem =
        Settings.instance.mostrarPinturas ? c.imagemAtual() : null;
    final meditacao = Settings.instance.meditacaoMontfort
        ? repo.meditacaoPara(passo, c.tipo)
        : null;
    final oracao = repo.oracoes[passo.oracaoId];
    final ehAnuncio = passo.fase == 'dezena' &&
        passo.oracaoId == 'pai_nosso' &&
        misterio != null;

    return Scaffold(
      backgroundColor: const Color(0xFF2A0E18),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tocar(d, constraints.maxWidth),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _fundo(cores, imagem),
                if (meditacao != null && !c.aguardandoTransicao)
                  _meditacaoTv(meditacao, ehAnuncio),
                _veu(),
                if (c.aguardandoTransicao)
                  _centroTransicao(cores)
                else if (ehAnuncio)
                  _centroAnuncio(cores, misterio)
                else
                  _rodape(cores, passo, misterio, imagem, oracao),
                _controles(cores),
              ],
            ),
          );
        },
      ),
    );
  }

  /// Pintura inteira (sem cortar rostos) sobre um fundo desfocado da
  /// própria pintura, que preenche as laterais da TV 16:9. Sem pintura
  /// (abertura, encerramento, devoção sem imagem): medalhão sobre bordô.
  Widget _fundo(AppCores cores, ImagemInfo? imagem) {
    if (imagem == null) {
      return Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.1,
            colors: [Color(0xFF6B1D2F), Color(0xFF2A0E18)],
          ),
        ),
        child: Center(child: Medalhao(tamanho: 150, cores: cores)),
      );
    }
    final caminho = 'assets/${imagem.arquivo}';
    final alinhamento = Alignment(
      (imagem.focalX * 2 - 1).clamp(-1.0, 1.0),
      (imagem.focalY * 2 - 1).clamp(-1.0, 1.0),
    );
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 600),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: Stack(
        key: ValueKey(caminho),
        fit: StackFit.expand,
        children: [
          Image.asset(
            caminho,
            fit: BoxFit.cover,
            alignment: alinhamento,
            cacheWidth: 480,
          ),
          BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
            child: Container(color: Colors.black.withValues(alpha: 0.35)),
          ),
          Image.asset(
            caminho,
            fit: BoxFit.contain,
            alignment: alinhamento,
            cacheWidth: 1600,
          ),
        ],
      ),
    );
  }

  /// Ponto de meditação em letra grande sobre a pintura (ou sobre o
  /// fundo bordô, sem pintura). Nos Luminosos, marca de criada por IA.
  Widget _meditacaoTv(Meditacao med, bool anuncio) {
    return Positioned(
      left: 56,
      right: 56,
      top: anuncio ? null : 64,
      bottom: anuncio ? 36 : null,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            med.ia
                ? 'MEDITAÇÃO · ${med.rotulo.toUpperCase()} · CRIADA POR IA'
                : 'MEDITAÇÃO DE MONTFORT · ${med.rotulo.toUpperCase()}',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Cinzel',
              fontSize: 17,
              letterSpacing: 2.6,
              color: Color(0xFFD4AF37),
              shadows: [Shadow(color: Colors.black, blurRadius: 10)],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '“${med.texto}”',
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontFamily: 'Cormorant Garamond',
              fontSize: 40,
              fontWeight: FontWeight.w600,
              height: 1.15,
              color: Colors.white,
              shadows: [Shadow(color: Colors.black, blurRadius: 14)],
            ),
          ),
        ],
      ),
    );
  }

  /// Véu escuro embaixo (e um pouco em cima) para o texto ler sobre
  /// qualquer pintura.
  Widget _veu() {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0x66000000),
            Color(0x00000000),
            Color(0x00000000),
            Color(0xCC000000),
          ],
          stops: [0.0, 0.22, 0.55, 1.0],
        ),
      ),
    );
  }

  /// Anúncio do mistério: título grande centralizado, tela de transição.
  Widget _centroAnuncio(AppCores cores, Misterio misterio) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(48, 24, 48, 72),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${misterio.numero}º MISTÉRIO ${nomeGrupoPt(misterio.grupo).toUpperCase()}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cinzel',
                fontSize: 20,
                letterSpacing: 3,
                color: Color(0xFFD4AF37),
                shadows: [Shadow(color: Colors.black, blurRadius: 12)],
              ),
            ),
            const SizedBox(height: 10),
            Text(
              misterio.titulo,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Cormorant Garamond',
                fontSize: 56,
                fontWeight: FontWeight.w600,
                height: 1.05,
                color: Colors.white,
                shadows: [Shadow(color: Colors.black, blurRadius: 16)],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${misterio.referencia} · Fruto: ${misterio.fruto}',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 19,
                color: Color(0xFFF3E9D2),
                shadows: [Shadow(color: Colors.black, blurRadius: 10)],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _centroTransicao(AppCores cores) {
    final proximo = _controller.proximoGrupoTransicao;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(48, 24, 48, 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'PAUSA ENTRE OS TERÇOS',
              style: TextStyle(
                fontFamily: 'Cinzel',
                fontSize: 20,
                letterSpacing: 3,
                color: Color(0xFFD4AF37),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              proximo == null
                  ? 'Respire um pouco.'
                  : 'A seguir: Mistérios ${nomeGrupoPt(proximo)}',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Cormorant Garamond',
                fontSize: 48,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'Avance com Volume + ou toque na tela quando estiver pronto.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 19,
                color: Color(0xFFF3E9D2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Rodapé da apresentação: mistério/devoção, conta com continhas e obra.
  Widget _rodape(
    AppCores cores,
    Passo passo,
    Misterio? misterio,
    ImagemInfo? imagem,
    Oracao? oracao,
  ) {
    final c = _controller;
    final titulo = misterio?.titulo ??
        passo.tituloExtra ??
        oracao?.titulo ??
        nomeDevocao(c.tipo, c.grupo);
    final subtitulo = misterio != null
        ? '${passo.dezena}ª dezena · Mistérios ${nomeGrupoPt(misterio.grupo)}'
        : nomeDevocao(c.tipo, c.grupo);
    final nomeConta = passo.tituloExtra ?? oracao?.titulo ?? 'Conta';
    final obra = imagem == null
        ? ''
        : [
            imagem.obra,
            if (imagem.artista.isNotEmpty) imagem.artista,
            if (imagem.ano != null) '${imagem.ano}',
          ].where((s) => s.isNotEmpty).join(' · ');

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(36, 12, 36, 26),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    subtitulo.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cinzel',
                      fontSize: 16,
                      letterSpacing: 2.4,
                      color: Color(0xFFD4AF37),
                      shadows: [Shadow(color: Colors.black, blurRadius: 8)],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cormorant Garamond',
                      fontSize: 42,
                      fontWeight: FontWeight.w600,
                      height: 1.05,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black, blurRadius: 12)],
                    ),
                  ),
                  if (obra.isNotEmpty)
                    Text(
                      obra,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        color: Color(0xFFE8DCC0),
                        shadows: [
                          Shadow(color: Colors.black, blurRadius: 8),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 24),
            if (passo.conta > 0)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$nomeConta ${passo.conta} de ${passo.totalContas}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 22,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                    ),
                  ),
                  const SizedBox(height: 8),
                  _continhas(passo.conta, passo.totalContas),
                ],
              )
            else if (passo.totalSecoes > 0)
              Text(
                '${passo.secao} de ${passo.totalSecoes}',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black, blurRadius: 10)],
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Continhas de progresso da dezena: rezadas douradas, atual destacada.
  Widget _continhas(int atual, int total) {
    if (total <= 0 || total > 24) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= total; i++) ...[
          Container(
            width: i == atual ? 15 : 11,
            height: i == atual ? 15 : 11,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < atual
                  ? const Color(0xFFD4AF37)
                  : i == atual
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.35),
              border: i == atual
                  ? Border.all(color: const Color(0xFFD4AF37), width: 2)
                  : null,
            ),
          ),
          if (i < total) const SizedBox(width: 7),
        ],
      ],
    );
  }

  /// Controles que somem: sair, voltar/avançar e pausa do guiado.
  Widget _controles(AppCores cores) {
    final c = _controller;
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: IgnorePointer(
        ignoring: !_controlesVisiveis,
        child: AnimatedOpacity(
          opacity: _controlesVisiveis ? 1 : 0,
          duration: const Duration(milliseconds: 300),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                _botaoTv(
                  Icons.close,
                  'Sair do Modo TV',
                  widget.onSair,
                ),
                const Spacer(),
                _botaoTv(Icons.chevron_left, 'Voltar', () {
                  _mostrarControles();
                  c.voltar();
                }),
                if (c.modo == ModoOracao.guiado) ...[
                  const SizedBox(width: 12),
                  _botaoTv(
                    c.pausado ? Icons.play_arrow : Icons.pause,
                    c.pausado ? 'Continuar' : 'Pausar',
                    () {
                      _mostrarControles();
                      if (c.pausado) {
                        c.retomarGuiado();
                      } else {
                        c.pausarGuiado();
                      }
                      setState(() {});
                    },
                  ),
                ],
                const SizedBox(width: 12),
                _botaoTv(Icons.chevron_right, 'Avançar', () {
                  _mostrarControles();
                  c.avancar();
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _botaoTv(IconData icone, String rotulo, VoidCallback onTap) {
    return Tooltip(
      message: rotulo,
      child: Material(
        color: Colors.black.withValues(alpha: 0.45),
        shape: const CircleBorder(
          side: BorderSide(color: Color(0xFFD4AF37), width: 1.2),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 56,
            height: 56,
            child: Icon(icone, color: Colors.white, size: 30),
          ),
        ),
      ),
    );
  }
}
