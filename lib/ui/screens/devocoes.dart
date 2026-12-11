import 'package:flutter/material.dart';
import '../../engine/terco.dart';
import '../iniciar.dart';
import '../widgets/common.dart';

/// Catálogo de devoções agrupado (esboço v2): tocar abre o detalhe,
/// o ▶ começa direto no último modo usado.
class DevocoesScreen extends StatefulWidget {
  const DevocoesScreen({super.key});
  @override
  State<DevocoesScreen> createState() => _DevocoesScreenState();
}

class _DevocoesScreenState extends State<DevocoesScreen> {
  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final settings = Settings.instance;
    const categorias = [
      'Misericórdia e Paixão',
      'Anjos e santos',
      'Espírito Santo',
    ];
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
                  child: Text(
                    'Devoções',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            Text(
              'Todas com volume, toque e guiado',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            for (final categoria in categorias) ...[
              const SizedBox(height: 24),
              Text(
                categoria.toUpperCase(),
                style: Theme.of(context).textTheme.labelMedium,
              ),
              const SizedBox(height: 10),
              Card(
                child: Column(
                  children: [
                    for (final (indice, d)
                        in catalogoDevocoes
                            .where((d) => d.categoria == categoria)
                            .indexed) ...[
                      if (indice > 0)
                        Divider(
                          height: 1,
                          indent: 72,
                          endIndent: 16,
                          color: cores.borda,
                        ),
                      ListTile(
                        leading: IconeDevocao(devocaoId: d.id, cores: cores),
                        title: Row(
                          children: [
                            Flexible(child: Text(d.nome)),
                            if (settings.ehFavorita(d.id)) ...[
                              const SizedBox(width: 6),
                              Icon(Icons.star, size: 16, color: cores.dourado),
                            ],
                          ],
                        ),
                        subtitle: Text(d.subtitulo),
                        trailing: IconButton(
                          icon: Icon(
                            Icons.play_circle_fill,
                            color: cores.primaria,
                            size: 32,
                          ),
                          tooltip: 'Começar direto',
                          onPressed: () async {
                            await comecarOracao(
                              context,
                              tipo: d.tipo,
                              grupo: 'gozosos',
                              devocaoId: d.id,
                              direto: true,
                            );
                            if (mounted) setState(() {});
                          },
                        ),
                        onTap: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DevocaoDetalheScreen(devocao: d),
                            ),
                          );
                          if (mounted) setState(() {});
                        },
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Detalhe de uma devoção: estrutura, passos, tempo, favoritar, começar.
class DevocaoDetalheScreen extends StatefulWidget {
  final DevocaoInfo devocao;
  const DevocaoDetalheScreen({super.key, required this.devocao});
  @override
  State<DevocaoDetalheScreen> createState() => _DevocaoDetalheScreenState();
}

class _DevocaoDetalheScreenState extends State<DevocaoDetalheScreen> {
  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final d = widget.devocao;
    final settings = Settings.instance;
    final favorita = settings.ehFavorita(d.id);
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
                  child: Text(
                    d.categoria.toUpperCase(),
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: IconeDevocao(devocaoId: d.id, cores: cores, tamanho: 72),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                d.nome,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            Center(
              child: Text(
                '${d.passos} passos${d.minutos > 0 ? ' · cerca de ${d.minutos} min' : ''}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  d.estrutura,
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  await comecarOracao(
                    context,
                    tipo: d.tipo,
                    grupo: 'gozosos',
                    devocaoId: d.id,
                  );
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.play_arrow),
                label: const Text('Começar a rezar'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () async {
                  await settings.alternarFavorita(d.id);
                  if (mounted) setState(() {});
                },
                icon: Icon(favorita ? Icons.star : Icons.star_border),
                label: Text(
                  favorita
                      ? 'Tirar das Minhas devoções'
                      : 'Fixar nas Minhas devoções',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                'Modo lembrado: ${nomeModo(settings.modoDaDevocao(d.id))} — o ▶ da lista começa direto nele.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
