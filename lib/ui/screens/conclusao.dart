import 'package:flutter/material.dart';
import '../../engine/terco.dart';
import '../widgets/common.dart';

class ConclusaoScreen extends StatelessWidget {
  const ConclusaoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final settings = Settings.instance;
    final c = TercoController.instance;
    final duracao = DateTime.now().difference(c.inicio);
    final minutos = duracao.inMinutes;
    final segundos = duracao.inSeconds % 60;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Medalhao(tamanho: 96, cores: cores)),
              const SizedBox(height: 20),
              Text('Terço concluído',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge),
              const SizedBox(height: 8),
              Text(
                '${nomeDevocao(c.tipo, c.grupo)} · ${minutos > 0 ? '$minutos min' : '$segundos s'}',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              Text(
                'Que a Virgem Maria leve suas intenções ao coração de seu Filho e o acompanhe com sua proteção de Mãe.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              const SizedBox(height: 24),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                            '${settings.sequenciaDias} dias seguidos rezando',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium),
                      ),
                      Text('${settings.historico.length} terços',
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: () =>
                    Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false),
                child: const Text('Voltar ao início'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/historico'),
                child: const Text('Ver histórico'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
