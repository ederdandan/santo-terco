import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../data/galeria.dart';
import '../../data/models.dart';
import '../../engine/terco.dart';
import '../widgets/common.dart';

/// Galeria de imagens: "Imagens do app" (pinturas que vêm com o app,
/// nunca deletáveis) e "Minhas imagens" (adicionadas pelo usuário,
/// deletáveis com confirmação). Regra do Eder, sem exceção.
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

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final doApp = _galeria.imagensDoApp;
    final minhas = _galeria.minhas;
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Text('Galeria de imagens',
                      style: Theme.of(context).textTheme.headlineMedium),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('MINHAS IMAGENS',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            Text(
                'As imagens que você adicionar. Só estas podem ser deletadas.',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            if (minhas.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                      'Você ainda não adicionou nenhuma imagem. Toque em "Adicionar imagem" para colocar uma foto sua — de um santo de devoção, da família, de uma igreja.',
                      style: Theme.of(context).textTheme.bodyMedium),
                ),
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
                itemBuilder: (ctx, i) {
                  final imagem = minhas[i];
                  return GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              _ImagemCheiaUsuario(imagem: imagem)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(File(imagem.caminho),
                          fit: BoxFit.cover,
                          cacheWidth: 300,
                          errorBuilder: (_, __, ___) => Container(
                              color: cores.fundo,
                              child: Icon(Icons.broken_image_outlined,
                                  color: cores.dourado))),
                    ),
                  );
                },
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _adicionar,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: const Text('Adicionar imagem'),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              title: const Text('Minhas imagens na oração'),
              subtitle: const Text(
                  'Inclui as suas imagens na rotação durante as dezenas.'),
              value: Settings.instance.incluirMinhasImagens,
              onChanged: (v) => Settings.instance
                  .update(() => Settings.instance.incluirMinhasImagens = v)
                  .then((_) => setState(() {})),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 24),
            Text('IMAGENS DO APP',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 6),
            Text(
                '${doApp.length} pinturas sacras que vêm com o Santo Terço. '
                'Elas fazem parte do app e não podem ser deletadas.',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
              ),
              itemCount: doApp.length,
              itemBuilder: (ctx, i) {
                final imagem = doApp[i];
                return GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => _ImagemCheiaApp(imagem: imagem)),
                  ),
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
        ),
      ),
    );
  }
}

/// Tela cheia de uma imagem do app: título, autor, ano. Sem excluir —
/// imagem do app não pode ser deletada.
class _ImagemCheiaApp extends StatelessWidget {
  final ImagemInfo imagem;
  const _ImagemCheiaApp({required this.imagem});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Expanded(
                  child: Text('Imagem do app',
                      style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
            Expanded(
              child: InteractiveViewer(
                child: Image.asset('assets/${imagem.arquivo}',
                    fit: BoxFit.contain),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(imagem.obra,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontFamily: 'Cormorant Garamond',
                          fontSize: 24,
                          color: Colors.white)),
                  const SizedBox(height: 4),
                  Text(
                      '${imagem.artista}${imagem.ano != null ? ' · ${imagem.ano}' : ''}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tela cheia de uma imagem do usuário: pode deletar, com confirmação.
class _ImagemCheiaUsuario extends StatelessWidget {
  final ImagemUsuario imagem;
  const _ImagemCheiaUsuario({required this.imagem});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
                const Expanded(
                  child: Text('Minha imagem',
                      style: TextStyle(color: Colors.white70)),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.white),
                  tooltip: 'Deletar imagem',
                  onPressed: () async {
                    final deletar = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Deletar esta imagem?'),
                        content: const Text(
                            'A imagem sai da galeria e do aparelho.'),
                        actions: [
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancelar')),
                          TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Deletar')),
                        ],
                      ),
                    );
                    if (deletar == true) {
                      await GaleriaStore.instance.deletar(imagem.id);
                      if (context.mounted) Navigator.pop(context);
                    }
                  },
                ),
              ],
            ),
            Expanded(
              child: InteractiveViewer(
                child: Image.file(File(imagem.caminho), fit: BoxFit.contain),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(imagem.titulo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontFamily: 'Cormorant Garamond',
                      fontSize: 24,
                      color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }
}
