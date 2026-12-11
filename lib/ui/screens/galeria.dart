import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/galeria.dart';
import '../../data/models.dart';
import '../../data/repository.dart';
import '../../engine/terco.dart';
import '../../theme/theme.dart';
import '../widgets/common.dart';
import '../widgets/visualizador.dart';

/// Galeria com grupos que abrem e fecham (v1.2.1, esboço aprovado):
/// abre recolhida cabendo numa tela, só "Minhas imagens" aberta.
/// Dois níveis: conjunto (Gozosos…) abre mostrando os 5 mistérios;
/// cada mistério abre mostrando suas 10 pinturas. "Abrir tudo" /
/// "Fechar tudo" no topo, estado persistido, e grupo fechado não
/// constrói nem decodifica miniatura nenhuma. Imagem do app nunca é
/// deletável; só as do usuário, com confirmação (regra do Eder).
class GaleriaScreen extends StatefulWidget {
  const GaleriaScreen({super.key});
  @override
  State<GaleriaScreen> createState() => _GaleriaScreenState();
}

class _GaleriaScreenState extends State<GaleriaScreen> {
  final _galeria = GaleriaStore.instance;

  /// Ids dos grupos abertos. Null = carregando o estado salvo;
  /// na primeira vez, só "Minhas imagens" aberta.
  Set<String>? _abertos;
  static const _chaveAbertos = 'galeriaGruposAbertos';

  @override
  void initState() {
    super.initState();
    _galeria.addListener(_onChange);
    _galeria.load();
    _carregarAbertos();
  }

  @override
  void dispose() {
    _galeria.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _carregarAbertos() async {
    final prefs = await SharedPreferences.getInstance();
    final salvos = prefs.getStringList(_chaveAbertos);
    if (mounted) setState(() => _abertos = salvos?.toSet() ?? {'minhas'});
  }

  Future<void> _salvarAbertos() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_chaveAbertos, _abertos!.toList());
  }

  void _alternar(String id) {
    setState(() {
      if (!_abertos!.remove(id)) _abertos!.add(id);
    });
    _salvarAbertos();
  }

  bool _aberto(String id) => _abertos?.contains(id) ?? id == 'minhas';

  Future<void> _adicionar() async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null) return;
      await _galeria.adicionar(picked.path);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Imagem adicionada à galeria.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Não foi possível adicionar: $e')),
        );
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
    final grupos = agruparImagensDoApp(Repository.instance);
    final totalApp = grupos.fold(0, (a, g) => a + g.imagens.length);
    final conjuntos = <String, List<GrupoGaleria>>{};
    final outros = <String, List<GrupoGaleria>>{};
    for (final g in grupos) {
      final destino = g.titulo.startsWith('Mistérios') ? conjuntos : outros;
      destino.putIfAbsent(g.titulo, () => []).add(g);
    }
    final todosIds = <String>{
      'minhas',
      for (final e in conjuntos.entries) ...[
        e.key,
        for (final g in e.value) '${g.titulo}|${g.subtitulo}',
      ],
      for (final e in outros.entries) ...[
        e.key,
        for (final g in e.value)
          if (g.subtitulo != null) '${g.titulo}|${g.subtitulo}',
      ],
    };

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  tooltip: 'Voltar',
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text(
                    'Galeria de imagens',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '$totalApp pinturas do app',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _abertos = {...todosIds});
                    _salvarAbertos();
                  },
                  child: const Text('Abrir tudo'),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => _abertos = {});
                    _salvarAbertos();
                  },
                  child: const Text('Fechar tudo'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _secaoMinhas(cores),
            for (final e in conjuntos.entries) ...[
              const SizedBox(height: 12),
              _secaoConjunto(cores, e.key, e.value),
            ],
            for (final e in outros.entries) ...[
              const SizedBox(height: 12),
              _secaoOutro(cores, e.key, e.value),
            ],
          ],
        ),
      ),
    );
  }

  Widget _cabecalho(
    AppCores cores, {
    required String id,
    required IconData icone,
    required String titulo,
    required String meta,
    bool subgrupo = false,
    String? numero,
  }) {
    final aberto = _aberto(id);
    return InkWell(
      onTap: () => _alternar(id),
      child: Padding(
        padding: EdgeInsets.fromLTRB(subgrupo ? 12 : 16, 12, 12, 12),
        child: Row(
          children: [
            if (numero != null)
              Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: cores.dourado),
                  color: cores.fundo,
                ),
                child: Text(
                  numero,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontWeight: FontWeight.w600,
                    color: cores.douradoTextoPequeno,
                  ),
                ),
              )
            else
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cores.fundo,
                  border: Border.all(color: cores.dourado),
                ),
                child: Icon(icone, size: 22, color: cores.douradoTextoPequeno),
              ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titulo,
                    style: subgrupo
                        ? Theme.of(context).textTheme.titleSmall
                        : Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(meta, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            AnimatedRotation(
              turns: aberto ? 0.25 : 0,
              duration: const Duration(milliseconds: 200),
              child: Icon(Icons.chevron_right, color: cores.textoSecundario),
            ),
          ],
        ),
      ),
    );
  }

  /// Expande/recolhe com animação. Fechado, não constrói o conteúdo.
  Widget _expansivel(String id, Widget Function() conteudo) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeInOut,
      alignment: Alignment.topCenter,
      child: _aberto(id) ? conteudo() : const SizedBox(width: double.infinity),
    );
  }

  Widget _grade(int total, Widget Function(int i) celula) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
        ),
        itemCount: total,
        itemBuilder: (ctx, i) => celula(i),
      ),
    );
  }

  Widget _miniaturaApp(AppCores cores, GrupoGaleria grupo, int i) {
    final ImagemInfo imagem = grupo.imagens[i];
    return GestureDetector(
      onTap: () => _abrirGrupo(grupo, i),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.asset(
          'assets/${imagem.arquivo}',
          fit: BoxFit.cover,
          cacheWidth: 300,
          alignment: Alignment(imagem.focalX * 2 - 1, imagem.focalY * 2 - 1),
          errorBuilder: (_, __, ___) => Container(
            color: cores.fundo,
            child: Icon(Icons.church_outlined, color: cores.dourado),
          ),
        ),
      ),
    );
  }

  Widget _secaoMinhas(AppCores cores) {
    final minhas = _galeria.minhas;
    return Card(
      child: Column(
        children: [
          _cabecalho(
            cores,
            id: 'minhas',
            icone: Icons.favorite_border,
            titulo: 'Minhas imagens',
            meta: minhas.isEmpty
                ? 'Nenhuma foto ainda · só estas podem ser apagadas'
                : '${minhas.length} ${minhas.length == 1 ? 'foto' : 'fotos'} · só estas podem ser apagadas',
          ),
          _expansivel(
            'minhas',
            () => Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (minhas.isEmpty)
                    Text(
                      'Você ainda não adicionou nenhuma imagem. Toque em "Adicionar imagem" para colocar uma foto sua — de um santo de devoção, da família, de uma igreja.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                          ),
                      itemCount: minhas.length,
                      itemBuilder: (ctx, i) => GestureDetector(
                        onTap: () => _abrirMinha(i),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(minhas[i].caminho),
                            fit: BoxFit.cover,
                            cacheWidth: 300,
                            errorBuilder: (_, __, ___) => Container(
                              color: cores.fundo,
                              child: Icon(
                                Icons.broken_image_outlined,
                                color: cores.dourado,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    onPressed: _adicionar,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Adicionar imagem'),
                  ),
                  SwitchListTile(
                    title: const Text('Minhas imagens na oração'),
                    subtitle: const Text(
                      'Inclui as suas imagens na rotação durante as dezenas.',
                    ),
                    value: Settings.instance.incluirMinhasImagens,
                    onChanged: (v) => Settings.instance
                        .update(
                          () => Settings.instance.incluirMinhasImagens = v,
                        )
                        .then((_) => setState(() {})),
                    contentPadding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconeConjunto(String titulo) {
    switch (titulo) {
      case 'Mistérios Gozosos':
        return Icons.local_florist_outlined;
      case 'Mistérios Luminosos':
        return Icons.wb_sunny_outlined;
      case 'Mistérios Dolorosos':
        return Icons.church_outlined;
      case 'Mistérios Gloriosos':
        return Icons.emoji_events_outlined;
      default:
        return Icons.church_outlined;
    }
  }

  Widget _subgrupos(
    AppCores cores,
    List<GrupoGaleria> grupos, {
    bool numerado = false,
  }) {
    return Column(
      children: [
        for (final g in grupos) ...[
          Divider(height: 1, indent: 16, endIndent: 16, color: cores.borda),
          _cabecalho(
            cores,
            id: '${g.titulo}|${g.subtitulo}',
            icone: Icons.image_outlined,
            numero: numerado ? g.subtitulo?.split('º').first : null,
            titulo: g.subtitulo ?? g.titulo,
            meta: '${g.imagens.length} pinturas',
            subgrupo: true,
          ),
          _expansivel(
            '${g.titulo}|${g.subtitulo}',
            () => _grade(g.imagens.length, (i) => _miniaturaApp(cores, g, i)),
          ),
        ],
      ],
    );
  }

  Widget _secaoConjunto(
    AppCores cores,
    String titulo,
    List<GrupoGaleria> misterios,
  ) {
    final total = misterios.fold(0, (a, g) => a + g.imagens.length);
    return Card(
      child: Column(
        children: [
          _cabecalho(
            cores,
            id: titulo,
            icone: _iconeConjunto(titulo),
            titulo: titulo,
            meta: '${misterios.length} mistérios · $total pinturas',
          ),
          _expansivel(
            titulo,
            () => _subgrupos(cores, misterios, numerado: true),
          ),
        ],
      ),
    );
  }

  Widget _secaoOutro(AppCores cores, String titulo, List<GrupoGaleria> grupos) {
    final total = grupos.fold(0, (a, g) => a + g.imagens.length);
    final icone = titulo == 'Divina Misericórdia'
        ? Icons.favorite_border
        : Icons.shield_outlined;
    if (grupos.length == 1 && grupos.first.subtitulo == null) {
      final g = grupos.first;
      return Card(
        child: Column(
          children: [
            _cabecalho(
              cores,
              id: titulo,
              icone: icone,
              titulo: titulo,
              meta: total == 1 ? '1 pintura' : '$total pinturas',
            ),
            _expansivel(
              titulo,
              () => _grade(g.imagens.length, (i) => _miniaturaApp(cores, g, i)),
            ),
          ],
        ),
      );
    }
    final nomes = grupos
        .map((g) => g.subtitulo)
        .whereType<String>()
        .join(' · ');
    return Card(
      child: Column(
        children: [
          _cabecalho(
            cores,
            id: titulo,
            icone: icone,
            titulo: titulo,
            meta: '$nomes · $total pinturas',
          ),
          _expansivel(titulo, () => _subgrupos(cores, grupos)),
        ],
      ),
    );
  }
}
