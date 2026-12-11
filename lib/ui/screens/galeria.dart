import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/galeria.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../engine/terco.dart';
import '../widgets/common.dart';
import '../widgets/visualizador.dart';

/// Galeria de imagens agrupada (v1.2.0): "Minhas imagens" e, depois,
/// as imagens do app por grupo — Mistérios Gozosos, Luminosos,
/// Dolorosos e Gloriosos (subgrupo por mistério), Divina Misericórdia
/// e Devoções. Imagem do app nunca é deletável; só as do usuário, com
/// confirmação (regra do Eder). Grades preguiçosas (slivers): só as
/// miniaturas visíveis são construídas/decodificadas.
class GaleriaScreen extends StatefulWidget {
  const GaleriaScreen({super.key});
  @override
  State<GaleriaScreen> createState() => _GaleriaScreenState();
}

class _GaleriaScreenState extends State<GaleriaScreen> {
  final _galeria = GaleriaStore.instance;

  @override
  void initState() {
    super.initState();
    _galeria.addListener(_onChange);
    _galeria.load();
  }

  @override
  void dispose() {
    _galeria.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _adicionar() async {
    try {
      final picked =
          await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      await _galeria.adicionar(picked.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Imagem adicionada à galeria.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Não foi possível adicionar: $e')));
      }
    }
  }

  void _abrirGrupo(GrupoGaleria grupo, int indice) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VisualizadorImagens(
          itens: grupo.imagens.map(ItemVisualizador.doApp).toList(),
          indiceInicial: indice,
          rotuloTopo: grupo.subtitulo == null
              ? grupo.titulo
              : '${grupo.titulo} · ${grupo.subtitulo}',
        ),
      ),
    );
  }

  void _abrirMinha(int indice) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VisualizadorImagens(
          itens: _galeria.minhas.map(ItemVisualizador.doUsuario).toList(),
          indiceInicial: indice,
          rotuloTopo: 'Minhas imagens',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final minhas = _galeria.minhas;
    final grupos = agruparImagensDoApp(Repository.instance);
    final totalApp = grupos.fold(0, (a, g) => a + g.imagens.length);
    final tema = Theme.of(context).textTheme;

    Widget cabecalho(String titulo, [String? subtitulo]) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo.toUpperCase(), style: tema.labelMedium),
              if (subtitulo != null) ...[
                const SizedBox(height: 2),
                Text(subtitulo, style: tema.bodySmall),
              ],
            ],
          ),
        );

    Widget grade({
      required int total,
      required Widget Function(int i) celula,
    }) =>
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
            ),
            itemCount: total,
            itemBuilder: (ctx, i) => celula(i),
          ),
        );

    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    ),
                    Expanded(
                      child: Text('Galeria de imagens',
                          style: tema.headlineMedium),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: cabecalho('Minhas imagens',
                  'As imagens que você adicionar. Só estas podem ser deletadas.'),
            ),
            if (minhas.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                          'Você ainda não adicionou nenhuma imagem. Toque em "Adicionar imagem" para colocar uma foto sua — de um santo de devoção, da família, de uma igreja.',
                          style: tema.bodyMedium),
                    ),
                  ),
                ),
              )
            else
              grade(
                total: minhas.length,
                celula: (i) => GestureDetector(
                  onTap: () => _abrirMinha(i),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(minhas[i].caminho),
                        fit: BoxFit.cover,
                        cacheWidth: 300,
                        errorBuilder: (_, __, ___) => Container(
                            color: cores.fundo,
                            child: Icon(Icons.broken_image_outlined,
                                color: cores.dourado))),
                  ),
                ),
              ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: _adicionar,
                        icon: const Icon(Icons.add_photo_alternate_outlined),
                        label: const Text('Adicionar imagem'),
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Minhas imagens na oração'),
                      subtitle: const Text(
                          'Inclui as suas imagens na rotação durante as dezenas.'),
                      value: Settings.instance.incluirMinhasImagens,
                      onChanged: (v) => Settings.instance
                          .update(
                              () => Settings.instance.incluirMinhasImagens = v)
                          .then((_) => setState(() {})),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: cabecalho('Imagens do app',
                  '$totalApp pinturas sacras que vêm com o Santo Terço, '
                  'agrupadas por mistério e devoção. Elas fazem parte do '
                  'app e não podem ser deletadas.'),
            ),
            for (final grupo in grupos) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(grupo.titulo,
                          style: tema.titleMedium?.copyWith(
                              fontFamily: 'Cormorant Garamond',
                              fontSize: 22)),
                      if (grupo.subtitulo != null)
                        Text(grupo.subtitulo!, style: tema.bodySmall),
                    ],
                  ),
                ),
              ),
              grade(
                total: grupo.imagens.length,
                celula: (i) {
                  final ImagemInfo imagem = grupo.imagens[i];
                  return GestureDetector(
                    onTap: () => _abrirGrupo(grupo, i),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset('assets/${imagem.arquivo}',
                          fit: BoxFit.cover,
                          cacheWidth: 300,
                          alignment: Alignment(
                              imagem.focalX * 2 - 1, imagem.focalY * 2 - 1),
                          errorBuilder: (_, __, ___) => Container(
                              color: cores.fundo,
                              child: Icon(Icons.church_outlined,
                                  color: cores.dourado))),
                    ),
                  );
                },
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}
