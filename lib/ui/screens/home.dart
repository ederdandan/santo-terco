import 'package:flutter/material.dart';
import '../../data/repository.dart';
import '../../engine/liturgia.dart';
import '../../engine/terco.dart';
import '../../theme/theme.dart';
import '../iniciar.dart';
import '../widgets/common.dart';
import 'devocoes.dart';
import 'rosario.dart';

/// Tela inicial (esboço v2): Continuar no topo quando há oração em
/// andamento, Terço de hoje, Rosário completo, Minhas devoções ★,
/// trocar os mistérios e histórico.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _progresso;
  int _tercosRosario = 3;

  @override
  void initState() {
    super.initState();
    _carregarProgresso();
  }

  Future<void> _carregarProgresso() async {
    final p = await TercoController.progressoSalvo();
    if (mounted) setState(() => _progresso = p);
  }

  Future<void> _depoisDeRezar() async {
    await _carregarProgresso();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final settings = Settings.instance;
    final hoje = DateTime.now();
    final grupo = grupoDoDia(hoje, domingosPeloTempo: settings.domingosPeloTempo);
    final tempo = tempoLiturgico(hoje);
    final misterios = Repository.instance.misteriosDoGrupo(grupo);
    final favoritas = [
      for (final id in settings.favoritas)
        if (devocaoPorId(id) != null) devocaoPorId(id)!,
    ];

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Row(
              children: [
                Text('✝',
                    style: TextStyle(
                        fontSize: 28,
                        color: cores.dourado,
                        fontWeight: FontWeight.w600)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Santo Terço',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.headlineMedium),
                ),
                IconButton(
                  icon: const Icon(Icons.photo_library_outlined),
                  tooltip: 'Galeria de imagens',
                  onPressed: () => Navigator.pushNamed(context, '/galeria'),
                ),
                IconButton(
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Ajustes',
                  onPressed: () async {
                    await Navigator.pushNamed(context, '/ajustes');
                    setState(() {});
                  },
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Badge(texto: nomeDiaSemana(hoje), preenchido: true, cores: cores),
                _Badge(
                    texto: 'Tempo ${nomeTempo(tempo)}',
                    preenchido: false,
                    cores: cores),
              ],
            ),
            if (_progresso != null) ...[
              const SizedBox(height: 16),
              Card(
                color: const Color(0xFFF1E7CF),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('CONTINUAR DE ONDE PAROU',
                          style: Theme.of(context).textTheme.labelMedium),
                      const SizedBox(height: 6),
                      Text(_descricaoProgresso(),
                          style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _continuar,
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Continuar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Medalhao(cores: cores),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('TERÇO DE HOJE',
                                  style: Theme.of(context).textTheme.labelMedium),
                              const SizedBox(height: 4),
                              Text('Mistérios ${nomeGrupo(grupo)}',
                                  style:
                                      Theme.of(context).textTheme.headlineMedium),
                              const SizedBox(height: 4),
                              Text(
                                  '${misterios.length} mistérios · cerca de 20 min',
                                  style: Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await comecarOracao(context,
                              tipo: TipoTerco.mariano,
                              grupo: grupo,
                              devocaoId: 'mariano');
                          await _depoisDeRezar();
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Começar a rezar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('ROSÁRIO COMPLETO',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Rezar o Rosário inteiro',
                        style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                        'Todos os mistérios em sequência, com pausa e continuação de onde parou.',
                        style: Theme.of(context).textTheme.bodySmall),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: cores.primaria),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          _opcaoRosario(cores, 3, '15 mistérios · ± 60 min'),
                          _opcaoRosario(cores, 4, '20 mistérios · ± 80 min'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => RosarioScreen(
                                    tercosIniciais: _tercosRosario)),
                          );
                          await _depoisDeRezar();
                        },
                        child: const Text('Ver como funciona'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text('MINHAS DEVOÇÕES ★',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.9,
              children: [
                for (final d in favoritas)
                  _DevocaoTile(
                    devocao: d,
                    cores: cores,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => DevocaoDetalheScreen(devocao: d)),
                      );
                      await _depoisDeRezar();
                    },
                    onPlay: () async {
                      await comecarOracao(context,
                          tipo: d.tipo,
                          grupo: grupo,
                          devocaoId: d.id,
                          direto: true);
                      await _depoisDeRezar();
                    },
                  ),
                _VerTodasTile(
                  cores: cores,
                  onTap: () async {
                    await Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const DevocoesScreen()),
                    );
                    await _depoisDeRezar();
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: const Text('Trocar os mistérios'),
                subtitle: const Text(
                    'Gozosos · Luminosos · Dolorosos · Gloriosos'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _trocarMisterios(grupo),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.pushNamed(context, '/historico'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${settings.sequenciaDias} dias seguidos',
                                style:
                                    Theme.of(context).textTheme.headlineMedium),
                            Text('${settings.totalTercos} terços rezados',
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      _Semana(cores: cores),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _opcaoRosario(AppCores cores, int tercos, String legenda) {
    final selecionado = _tercosRosario == tercos;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tercosRosario = tercos),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            color: selecionado ? cores.primaria : cores.superficie,
            borderRadius: BorderRadius.horizontal(
              left: Radius.circular(tercos == 3 ? 11 : 0),
              right: Radius.circular(tercos == 4 ? 11 : 0),
            ),
          ),
          child: Column(
            children: [
              Text('$tercos terços',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: selecionado
                          ? const Color(0xFFF9F5EB)
                          : cores.primaria)),
              Text(legenda,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12,
                      color: selecionado
                          ? const Color(0xFFF9F5EB)
                          : cores.textoSecundario)),
            ],
          ),
        ),
      ),
    );
  }

  String _descricaoProgresso() {
    final p = _progresso!;
    final tipo = TipoTerco.values[p['tipo'] as int];
    final grupo = p['grupo'] as String;
    final inicio = DateTime.parse(p['inicio'] as String);
    final hora =
        '${inicio.hour.toString().padLeft(2, '0')}:${inicio.minute.toString().padLeft(2, '0')}';
    final hoje = DateTime.now();
    final quando = inicio.year == hoje.year &&
            inicio.month == hoje.month &&
            inicio.day == hoje.day
        ? 'hoje'
        : 'ontem';
    final onde = descricaoOndeParou(tipo, grupo, p['indice'] as int,
        livreTotal: p['livreTotal'] as int? ?? 50);
    return '$onde · $quando, $hora';
  }

  Future<void> _continuar() async {
    final p = _progresso!;
    final tipo = TipoTerco.values[p['tipo'] as int];
    final modo = ModoOracao.values[p['modo'] as int];
    await comecarOracao(
      context,
      tipo: tipo,
      grupo: p['grupo'] as String,
      modoFixo: modo,
      continuarDe: p['indice'] as int,
      livreTotal: p['livreTotal'] as int?,
    );
    await _depoisDeRezar();
  }

  Future<void> _trocarMisterios(String grupoHoje) async {
    final cores = coresDe(context);
    final escolhido = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => Container(
        color: cores.superficie,
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Mistérios marianos',
                style: Theme.of(ctx).textTheme.headlineMedium),
            const SizedBox(height: 8),
            for (final g in ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'])
              ListTile(
                title: Text('Mistérios ${nomeGrupoPt(g)}'),
                subtitle: Text(g == grupoHoje
                    ? 'Terço de hoje'
                    : '5 mistérios · cerca de 20 min'),
                trailing: const Icon(Icons.play_circle_fill),
                onTap: () => Navigator.pop(ctx, g),
              ),
          ],
        ),
      ),
    );
    if (escolhido == null || !mounted) return;
    await comecarOracao(context,
        tipo: TipoTerco.mariano, grupo: escolhido, devocaoId: 'mariano');
    await _depoisDeRezar();
  }
}

class _DevocaoTile extends StatelessWidget {
  final DevocaoInfo devocao;
  final AppCores cores;
  final VoidCallback onTap;
  final VoidCallback onPlay;
  const _DevocaoTile(
      {required this.devocao,
      required this.cores,
      required this.onTap,
      required this.onPlay});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(devocao.icone,
                      style: TextStyle(fontSize: 20, color: cores.dourado)),
                  const Spacer(),
                  InkWell(
                    onTap: onPlay,
                    child: Icon(Icons.play_circle_fill,
                        color: cores.primaria, size: 28),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(devocao.nome,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              Text(devocao.subtitulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _VerTodasTile extends StatelessWidget {
  final AppCores cores;
  final VoidCallback onTap;
  const _VerTodasTile({required this.cores, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('☰', style: TextStyle(fontSize: 20, color: cores.dourado)),
              const SizedBox(height: 6),
              const Text('Ver todas',
                  style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 15,
                      fontWeight: FontWeight.w600)),
              Text('Catálogo completo',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final String texto;
  final bool preenchido;
  final AppCores cores;
  const _Badge(
      {required this.texto, required this.preenchido, required this.cores});
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: preenchido ? cores.primaria : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
            color: preenchido ? cores.primaria : cores.douradoTextoPequeno),
      ),
      child: Text(texto,
          style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: preenchido
                  ? (cores == pergaminho
                      ? const Color(0xFFF9F5EB)
                      : const Color(0xFF0F2340))
                  : cores.texto)),
    );
  }
}

class _Semana extends StatelessWidget {
  final AppCores cores;
  const _Semana({required this.cores});
  @override
  Widget build(BuildContext context) {
    final settings = Settings.instance;
    final hoje = DateTime.now();
    const letras = ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'];
    return Column(
      children: [
        Row(
          children: List.generate(7, (i) {
            final d = hoje.subtract(Duration(days: (hoje.weekday % 7) - i));
            final rezou = settings.rezouNoDia(d);
            final ehHoje =
                d.year == hoje.year && d.month == hoje.month && d.day == hoje.day;
            return Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rezou ? cores.dourado : Colors.transparent,
                    border: Border.all(
                        color: ehHoje ? cores.primaria : cores.dourado,
                        width: ehHoje ? 2 : 1),
                  ),
                ),
                const SizedBox(height: 2),
                Text(letras[i],
                    style: TextStyle(
                        fontSize: 11,
                        color: cores.texto,
                        fontWeight:
                            ehHoje ? FontWeight.bold : FontWeight.normal)),
              ],
            );
          }),
        ),
      ],
    );
  }
}
