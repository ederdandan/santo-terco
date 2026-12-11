import 'dart:io';
import 'package:flutter/material.dart';
import '../../data/galeria.dart';
import '../../data/models.dart';

/// Um item do visualizador de imagens em tela cheia.
class ItemVisualizador {
  final ImageProvider provedor;
  final String titulo;
  final String? subtitulo;

  /// Só imagens do usuário têm exclusão (regra do Eder). Null = sem botão.
  final Future<bool> Function()? aoDeletar;
  const ItemVisualizador({
    required this.provedor,
    required this.titulo,
    this.subtitulo,
    this.aoDeletar,
  });

  factory ItemVisualizador.doApp(ImagemInfo imagem) => ItemVisualizador(
    provedor: AssetImage('assets/${imagem.arquivo}'),
    titulo: imagem.obra,
    subtitulo:
        '${imagem.artista}${imagem.ano != null ? ' · ${imagem.ano}' : ''}',
  );

  factory ItemVisualizador.doUsuario(ImagemUsuario imagem) => ItemVisualizador(
    provedor: FileImage(File(imagem.caminho)),
    titulo: imagem.titulo,
    aoDeletar: () => GaleriaStore.instance.deletar(imagem.id),
  );
}

/// Visualização de imagens em tela cheia com navegação (v1.2.0):
/// deslizar para os lados ou tocar nas setas ‹ › passa para a imagem
/// anterior/seguinte do mesmo grupo, com contador "Imagem X de N" e
/// título/autor atualizando. Fechar no X. Navegar aqui é só olhar —
/// não avança conta nenhuma da oração.
class VisualizadorImagens extends StatefulWidget {
  final List<ItemVisualizador> itens;
  final int indiceInicial;
  final String? rotuloTopo; // ex.: "Mistérios Gozosos" / conta da oração
  const VisualizadorImagens({
    super.key,
    required this.itens,
    this.indiceInicial = 0,
    this.rotuloTopo,
  });

  @override
  State<VisualizadorImagens> createState() => _VisualizadorImagensState();
}

class _VisualizadorImagensState extends State<VisualizadorImagens> {
  late final PageController _paginas;
  late int _indice;
  late List<ItemVisualizador> _itens;

  @override
  void initState() {
    super.initState();
    _itens = [...widget.itens];
    _indice = widget.indiceInicial.clamp(0, _itens.length - 1);
    _paginas = PageController(initialPage: _indice);
    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheVizinhas());
  }

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  /// Decodifica anterior/seguinte no tamanho da tela para o deslize
  /// não piscar nem esperar o WebP de 1080px abrir na hora.
  void _precacheVizinhas() {
    if (!mounted) return;
    final largura =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(600, 1440);
    for (final i in [_indice - 1, _indice + 1]) {
      if (i >= 0 && i < _itens.length) {
        precacheImage(ResizeImage(_itens[i].provedor, width: largura), context);
      }
    }
  }

  void _irPara(int i) {
    if (i < 0 || i >= _itens.length) return;
    _paginas.animateToPage(
      i,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  Future<void> _deletarAtual() async {
    final item = _itens[_indice];
    if (item.aoDeletar == null) return;
    final deletar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Deletar esta imagem?'),
        content: const Text('A imagem sai da galeria e do aparelho.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Deletar'),
          ),
        ],
      ),
    );
    if (deletar != true) return;
    await item.aoDeletar!();
    if (!mounted) return;
    if (_itens.length == 1) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _itens.removeAt(_indice);
      if (_indice >= _itens.length) _indice = _itens.length - 1;
    });
    _paginas.jumpToPage(_indice);
    _precacheVizinhas();
  }

  @override
  Widget build(BuildContext context) {
    final item = _itens[_indice];
    final larguraTela =
        (MediaQuery.sizeOf(context).width *
                MediaQuery.devicePixelRatioOf(context))
            .round()
            .clamp(600, 1440);
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  tooltip: 'Fechar',
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    widget.rotuloTopo ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ),
                if (item.aoDeletar != null)
                  IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white),
                    tooltip: 'Deletar imagem',
                    onPressed: _deletarAtual,
                  ),
              ],
            ),
            Expanded(
              child: Stack(
                children: [
                  PageView.builder(
                    controller: _paginas,
                    itemCount: _itens.length,
                    onPageChanged: (i) {
                      setState(() => _indice = i);
                      _precacheVizinhas();
                    },
                    itemBuilder: (ctx, i) => InteractiveViewer(
                      child: Center(
                        child: Image(
                          image: ResizeImage(
                            _itens[i].provedor,
                            width: larguraTela,
                          ),
                          fit: BoxFit.contain,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.broken_image_outlined,
                            size: 80,
                            color: Colors.white54,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (_indice > 0)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: _Seta(
                        icone: Icons.chevron_left,
                        tooltip: 'Imagem anterior',
                        onTap: () => _irPara(_indice - 1),
                      ),
                    ),
                  if (_indice < _itens.length - 1)
                    Align(
                      alignment: Alignment.centerRight,
                      child: _Seta(
                        icone: Icons.chevron_right,
                        tooltip: 'Próxima imagem',
                        onTap: () => _irPara(_indice + 1),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                children: [
                  Text(
                    item.titulo,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Cormorant Garamond',
                      fontSize: 24,
                      color: Colors.white,
                    ),
                  ),
                  if (item.subtitulo != null && item.subtitulo!.isNotEmpty)
                    Text(
                      item.subtitulo!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    'Imagem ${_indice + 1} de ${_itens.length}',
                    style: const TextStyle(color: Colors.white54, fontSize: 13),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Seta extends StatelessWidget {
  final IconData icone;
  final String tooltip;
  final VoidCallback onTap;
  const _Seta({
    required this.icone,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Material(
        color: Colors.black54,
        shape: const CircleBorder(),
        child: IconButton(
          icon: Icon(icone, color: Colors.white, size: 32),
          tooltip: tooltip,
          onPressed: onTap,
        ),
      ),
    );
  }
}
