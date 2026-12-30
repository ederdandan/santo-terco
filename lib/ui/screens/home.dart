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
/// andamento, Terço de hoje (com "Rezar outro terço" e "Rezei fora do
/// app" no próprio cartão), Rosário completo, Minhas
/// devoções ★ e histórico/sequência.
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
    final grupo = grupoDoDia(
      hoje,
      domingosPeloTempo: settings.domingosPeloTempo,
    );
    final tempo = tempoLiturgico(hoje);
    // Domingo seguindo o tempo litúrgico pode parecer "errado" para
    // quem espera os Gloriosos: o cartão explica em uma linha.
    final explicacaoDomingo =
        hoje.weekday == DateTime.sunday && settings.domingosPeloTempo
        ? switch (tempo) {
            TempoLiturgico.advento =>
              'Domingo do Advento: hoje os Gozosos.',
            TempoLiturgico.natal => 'Domingo do tempo do Natal: hoje os Gozosos.',
            TempoLiturgico.quaresma =>
              'Domingo da Quaresma: hoje os Dolorosos.',
            _ => null,
          }
        : null;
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
                Text(
                  '✝',
                  style: TextStyle(
                    fontSize: 28,
                    color: cores.dourado,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Santo Terço',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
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
                _Badge(
                  texto: nomeDiaSemana(hoje),
                  preenchido: true,
                  cores: cores,
                ),
                _Badge(
                  texto: 'Tempo ${nomeTempo(tempo)}',
                  preenchido: false,
                  cores: cores,
                ),
              ],
            ),
            if (_progresso != null) ...[
              const SizedBox(height: 16),
              Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: cores.primaria, width: 1.5),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CONTINUAR DE ONDE PAROU',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _descricaoProgresso(),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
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
                              Text(
                                'TERÇO DE HOJE',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Mistérios ${nomeGrupo(grupo)}',
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${misterios.length} mistérios · cerca de 20 min',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              if (explicacaoDomingo != null) ...[
                                const SizedBox(height: 4),
                                Text(
                                  explicacaoDomingo,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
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
                          await comecarOracao(
                            context,
                            tipo: TipoTerco.mariano,
                            grupo: grupo,
                            devocaoId: 'mariano',
                          );
                          await _depoisDeRezar();
                        },
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Começar a rezar'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _trocarMisterios(grupo),
                        icon: const Icon(Icons.swap_horiz),
                        label: const Text('Rezar outro terço'),
                      ),
                    ),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton.icon(
                        onPressed: () => _marcarForaDoApp(grupo),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Rezei fora do app'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'ROSÁRIO COMPLETO',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Rezar o Rosário inteiro',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Todos os mistérios em sequência, com pausa e continuação de onde parou.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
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
                              builder: (_) =>
                                  RosarioScreen(tercosIniciais: _tercosRosario),
                            ),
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
            Text(
              'MINHAS DEVOÇÕES ★',
              style: Theme.of(context).textTheme.labelMedium,
            ),
            const SizedBox(height: 12),
            _gradeDevocoes(cores, grupo, favoritas),
            const SizedBox(height: 16),
            CartaoSequencia(
              diasSeguidos: settings.sequenciaDias,
              totalTercos: settings.totalTercos,
              rezouNoDia: settings.rezouNoDia,
              cores: cores,
              onTap: () => Navigator.pushNamed(context, '/historico'),
            ),
          ],
        ),
      ),
    );
  }

  /// Grade 2 colunas com altura pelo conteúdo (o GridView com
  /// childAspectRatio fixo cortava o subtítulo dos cartões, v1.2.1).
  Widget _gradeDevocoes(
    AppCores cores,
    String grupo,
    List<DevocaoInfo> favoritas,
  ) {
    final tiles = <Widget>[
      for (final d in favoritas)
        _DevocaoTile(
          devocao: d,
          cores: cores,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DevocaoDetalheScreen(devocao: d),
              ),
            );
            await _depoisDeRezar();
          },
          onPlay: () async {
            await comecarOracao(
              context,
              tipo: d.tipo,
              grupo: grupo,
              devocaoId: d.id,
              direto: true,
            );
            await _depoisDeRezar();
          },
        ),
      _VerTodasTile(
        cores: cores,
        onTap: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const DevocoesScreen()),
          );
          await _depoisDeRezar();
        },
      ),
    ];
    final linhas = <Widget>[];
    for (var i = 0; i < tiles.length; i += 2) {
      linhas.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: tiles[i]),
              const SizedBox(width: 12),
              Expanded(
                child: i + 1 < tiles.length
                    ? tiles[i + 1]
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < tiles.length) linhas.add(const SizedBox(height: 12));
    }
    return Column(children: linhas);
  }

  Widget _opcaoRosario(AppCores cores, int tercos, String legenda) {
    final selecionado = _tercosRosario == tercos;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _tercosRosario = tercos),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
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
                  fontSize: 15,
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

  String _descricaoProgresso() {
    final p = _progresso!;
    final tipo = TipoTerco.values[p['tipo'] as int];
    final grupo = p['grupo'] as String;
    final inicio = DateTime.parse(p['inicio'] as String);
    final hora =
        '${inicio.hour.toString().padLeft(2, '0')}:${inicio.minute.toString().padLeft(2, '0')}';
    final hoje = DateTime.now();
    final quando =
        inicio.year == hoje.year &&
            inicio.month == hoje.month &&
            inicio.day == hoje.day
        ? 'hoje'
        : 'ontem';
    final onde = descricaoOndeParou(
      tipo,
      grupo,
      p['indice'] as int,
      livreTotal: p['livreTotal'] as int? ?? 50,
    );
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

  /// "Rezar outro terço": os 4 grupos, marcando o de hoje. Escolhido,
  /// segue o fluxo normal (folha de modo, TV, Montfort).
  Future<void> _trocarMisterios(String grupoHoje) async {
    final cores = coresDe(context);
    const diasDoGrupo = {
      'gozosos': 'segunda e sábado',
      'luminosos': 'quinta-feira',
      'dolorosos': 'terça e sexta',
      'gloriosos': 'quarta e domingo',
    };
    final escolhido = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Material(
        color: cores.superficie,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rezar outro terço',
              style: Theme.of(ctx).textTheme.headlineMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'O terço de hoje é só uma sugestão — escolha o que quiser rezar.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            for (final g in ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'])
              ListTile(
                title: Text('Mistérios ${nomeGrupoPt(g)}'),
                subtitle: Text(
                  g == grupoHoje
                      ? 'Terço de hoje · ${diasDoGrupo[g]}'
                      : '5 mistérios · ${diasDoGrupo[g]}',
                ),
                trailing: Icon(
                  g == grupoHoje
                      ? Icons.check_circle
                      : Icons.play_circle_fill,
                ),
                onTap: () => Navigator.pop(ctx, g),
              ),
            ],
          ),
        ),
      ),
    );
    if (escolhido == null || !mounted) return;
    await comecarOracao(
      context,
      tipo: TipoTerco.mariano,
      grupo: escolhido,
      devocaoId: 'mariano',
    );
    await _depoisDeRezar();
  }

  /// "Rezei fora do app": marca no histórico/sequência uma oração
  /// rezada sem o app (terço na mão, igreja, rádio...). Só controle.
  Future<void> _marcarForaDoApp(String grupoHoje) async {
    final cores = coresDe(context);
    final opcoes = <_OpcaoManual>[
      _OpcaoManual(
        rotulo: 'Mistérios ${nomeGrupoPt(grupoHoje)} (terço de hoje)',
        devocao: nomeDevocao(TipoTerco.mariano, grupoHoje),
        tercos: 1,
      ),
      for (final g in ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'])
        if (g != grupoHoje)
          _OpcaoManual(
            rotulo: 'Mistérios ${nomeGrupoPt(g)}',
            devocao: nomeDevocao(TipoTerco.mariano, g),
            tercos: 1,
          ),
      const _OpcaoManual(
        rotulo: 'Rosário completo (3 terços)',
        devocao: 'Rosário completo (3 terços)',
        tercos: 3,
      ),
      const _OpcaoManual(
        rotulo: 'Rosário completo (4 terços)',
        devocao: 'Rosário completo (4 terços)',
        tercos: 4,
      ),
      for (final d in catalogoDevocoes)
        if (d.id != 'livre')
          _OpcaoManual(rotulo: d.nome, devocao: d.nome, tercos: 1),
    ];
    var selecionada = opcoes.first;
    var ontem = false;

    final confirmar = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Material(
          color: cores.superficie,
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.88,
            ),
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Rezei fora do app',
                style: Theme.of(ctx).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text(
                'Marca no histórico e na sequência, como se tivesse rezado pelo app.',
                style: Theme.of(ctx).textTheme.bodySmall,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Hoje'),
                    selected: !ontem,
                    onSelected: (_) => setSheetState(() => ontem = false),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Ontem'),
                    selected: ontem,
                    onSelected: (_) => setSheetState(() => ontem = true),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final op in opcoes)
                      ListTile(
                        dense: true,
                        leading: Icon(
                          op == selecionada
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                        ),
                        title: Text(op.rotulo),
                        onTap: () => setSheetState(() => selecionada = op),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(ctx, true),
                  icon: const Icon(Icons.check),
                  label: const Text('Marcar como rezado'),
                ),
              ),
              ],
            ),
          ),
        ),
      ),
    );
    if (confirmar != true || !mounted) return;

    final settings = Settings.instance;
    final dia = ontem
        ? DateTime.now().subtract(const Duration(days: 1))
        : DateTime.now();
    if (settings.jaMarcouManual(devocao: selecionada.devocao, dia: dia)) {
      final deNovo = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Já marcado'),
          content: Text(
            'Você já marcou "${selecionada.devocao}" como rezado fora do app '
            '${ontem ? 'ontem' : 'hoje'}. Marcar de novo?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Marcar de novo'),
            ),
          ],
        ),
      );
      if (deNovo != true || !mounted) return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final item = await settings.registrarManual(
      devocao: selecionada.devocao,
      dia: dia,
      tercos: selecionada.tercos,
    );
    if (mounted) setState(() {});
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Marcado: ${selecionada.devocao} · ${ontem ? 'ontem' : 'hoje'} (fora do app)',
        ),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () async {
            await settings.removerHistoricoItem(item);
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }
}

/// Uma opção da folha "Rezei fora do app".
class _OpcaoManual {
  final String rotulo;
  final String devocao; // nome gravado no histórico (igual ao do app)
  final int tercos;
  const _OpcaoManual({
    required this.rotulo,
    required this.devocao,
    required this.tercos,
  });
}

class _DevocaoTile extends StatelessWidget {
  final DevocaoInfo devocao;
  final AppCores cores;
  final VoidCallback onTap;
  final VoidCallback onPlay;
  const _DevocaoTile({
    required this.devocao,
    required this.cores,
    required this.onTap,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconeDevocao(devocaoId: devocao.id, cores: cores),
                  const Spacer(),
                  IconButton(
                    icon: Icon(
                      Icons.play_circle_fill,
                      color: cores.primaria,
                      size: 28,
                    ),
                    tooltip: 'Começar direto',
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    onPressed: onPlay,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                devocao.nome,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                devocao.subtitulo,
                maxLines: 2,
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: cores.fundo,
                  border: Border.all(color: cores.dourado),
                ),
                child: Icon(
                  Icons.list_alt_outlined,
                  size: 22,
                  color: cores.douradoTextoPequeno,
                ),
              ),
              const SizedBox(height: 8),
              Text('Ver todas', style: Theme.of(context).textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(
                'Catálogo completo',
                maxLines: 2,
                style: Theme.of(context).textTheme.bodySmall,
              ),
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
  const _Badge({
    required this.texto,
    required this.preenchido,
    required this.cores,
  });
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: preenchido ? cores.primaria : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: preenchido ? cores.primaria : cores.douradoTextoPequeno,
        ),
      ),
      child: Text(
        texto,
        style: TextStyle(
          fontFamily: 'Inter',
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: preenchido ? corSobrePrimaria(cores) : cores.texto,
        ),
      ),
    );
  }
}
