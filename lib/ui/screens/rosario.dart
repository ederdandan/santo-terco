import 'package:flutter/material.dart';
import '../../engine/terco.dart';
import '../../theme/theme.dart';
import '../iniciar.dart';
import '../widgets/common.dart';

/// Escolha do Rosário completo: 3 terços (15 mistérios) ou 4 terços
/// (20 mistérios), conforme o esboço v2.
class RosarioScreen extends StatefulWidget {
  final int tercosIniciais;
  const RosarioScreen({super.key, this.tercosIniciais = 3});
  @override
  State<RosarioScreen> createState() => _RosarioScreenState();
}

class _RosarioScreenState extends State<RosarioScreen> {
  late int _tercos;

  @override
  void initState() {
    super.initState();
    _tercos = widget.tercosIniciais;
  }

  List<String> get _grupos => _tercos == 3
      ? ['gozosos', 'dolorosos', 'gloriosos']
      : ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'];

  static const _resumos = {
    'gozosos': 'Anunciação → Encontro no Templo',
    'luminosos': 'Batismo no Jordão → Instituição da Eucaristia',
    'dolorosos': 'Agonia no Horto → Crucifixão',
    'gloriosos': 'Ressurreição → Coroação de Maria',
  };

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final passos = _tercos == 3 ? 191 : 251;
    final aveMarias = _tercos == 3 ? 150 : 200;
    final minutos = _tercos == 3 ? 60 : 80;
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
                    'Rosário completo',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
              ],
            ),
            Text(
              'Uma só oração, em sequência',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: cores.primaria),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  _opcao(cores, 3, 'Tradicional · 15 mistérios'),
                  _opcao(cores, 4, 'Com Luminosos · 20'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (var i = 0; i < _grupos.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Container(
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: cores.dourado),
                                color: cores.fundo,
                              ),
                              child: Text('${i + 1}'),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Mistérios ${nomeGrupoPt(_grupos[i])}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  Text(
                                    _resumos[_grupos[i]] ?? '',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_tercos == 3)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'No de 4 terços, os Luminosos entram entre os Gozosos e os Dolorosos, na ordem da vida de Jesus.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Como fica durante a oração',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    BarrasProgresso(total: _tercos * 5, atual: 6, cores: cores),
                    const SizedBox(height: 8),
                    Text(
                      '${_tercos * 5} barrinhas, uma por mistério. A abertura (Creio, Pai-Nosso, 3 Ave-Marias) é rezada uma vez só, no começo, e a Salve-Rainha uma vez só, no fim. Entre um terço e outro, o app pausa e anuncia o próximo conjunto — Volume+ continua quando você quiser.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$passos passos · $aveMarias Ave-Marias · cerca de $minutos min',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontWeight: FontWeight.w600,
                        color: cores.douradoTextoPequeno,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pode pausar e continuar',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Saiu no meio? Na tela inicial aparece "Continuar de onde parou", e o volume com a tela apagada funciona igual, do começo ao fim. Sair nunca apaga o progresso.',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => comecarOracao(
                  context,
                  tipo: _tercos == 3 ? TipoTerco.rosario3 : TipoTerco.rosario4,
                  grupo: 'gozosos',
                  devocaoId: 'rosario$_tercos',
                  direto: true,
                ),
                icon: const Icon(Icons.play_arrow),
                label: Text('Começar o Rosário de $_tercos terços'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () => comecarOracao(
                  context,
                  tipo: _tercos == 3 ? TipoTerco.rosario3 : TipoTerco.rosario4,
                  grupo: 'gozosos',
                  devocaoId: 'rosario$_tercos',
                ),
                child: const Text('Escolher o modo (volume · toque · guiado)'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _opcao(AppCores cores, int tercos, String legenda) {
    final selecionado = _tercos == tercos;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tercos = tercos),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: selecionado ? cores.primaria : cores.superficie,
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(tercos == 3 ? 11 : 0),
              right: Radius.circular(tercos == 4 ? 11 : 0),
            ),
          ),
          child: Column(
            children: [
              Text(
                '$tercos terços',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: selecionado ? corSobrePrimaria(cores) : cores.primaria,
                ),
              ),
              Text(
                legenda,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: selecionado
                      ? corSobrePrimaria(cores)
                      : cores.textoSecundario,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
