import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../data/repository.dart';
import '../../engine/liturgia.dart';
import '../../engine/terco.dart';
import '../../hardware/feedback.dart';
import '../../main.dart' show aplicarWakeLock;
import '../../theme/theme.dart';
import '../widgets/common.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _progresso;

  @override
  void initState() {
    super.initState();
    _carregarProgresso();
  }

  Future<void> _carregarProgresso() async {
    final p = await TercoController.progressoSalvo();
    if (mounted) setState(() => _progresso = p);
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final settings = Settings.instance;
    final hoje = DateTime.now();
    final grupo = grupoDoDia(hoje,
        domingosPeloTempo: settings.domingosPeloTempo);
    final tempo = tempoLiturgico(hoje);
    final repo = Repository.instance;
    final misterios = repo.misteriosDoGrupo(grupo);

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
                  icon: const Icon(Icons.settings_outlined),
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
                    cores: cores),
                _Badge(
                    texto: 'Tempo ${nomeTempo(tempo)}',
                    preenchido: false,
                    cores: cores),
              ],
            ),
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
                                  style:
                                      Theme.of(context).textTheme.labelMedium),
                              const SizedBox(height: 4),
                              Text('Mistérios ${nomeGrupo(grupo)}',
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium),
                              const SizedBox(height: 4),
                              Text(
                                  '${misterios.length} mistérios · cerca de 20 min',
                                  style:
                                      Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: () =>
                            _escolherModo(context, TipoTerco.mariano, grupo),
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('Começar a rezar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_progresso != null) ...[
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFFF1E7CF),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _continuar(context),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Row(
                          children: List.generate(5, (i) {
                            final feito =
                                (_progresso!['indice'] as int) >
                                    (i * ((_progresso!['total'] as int) ~/ 5));
                            return Container(
                              width: 12,
                              height: 12,
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: feito
                                    ? cores.dourado
                                    : Colors.transparent,
                                border: Border.all(color: cores.dourado),
                              ),
                            );
                          }),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Continuar de onde parou',
                                  style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: cores.texto)),
                              Text(_descricaoProgresso(),
                                  style:
                                      Theme.of(context).textTheme.bodySmall),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right, color: cores.texto),
                      ],
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            Text('OUTRAS DEVOÇÕES',
                style: Theme.of(context).textTheme.labelMedium),
            const SizedBox(height: 12),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 2.6,
              children: [
                for (final g in ['gozosos', 'dolorosos', 'gloriosos', 'luminosos'])
                  _DevocaoBotao(
                    titulo: nomeGrupo(g),
                    cores: cores,
                    onTap: () =>
                        _escolherModo(context, TipoTerco.mariano, g),
                  ),
                _DevocaoBotao(
                  titulo: 'Divina Misericórdia',
                  cores: cores,
                  onTap: () =>
                      _escolherModo(context, TipoTerco.misericordia, grupo),
                ),
                _DevocaoBotao(
                  titulo: 'Terço Livre',
                  cores: cores,
                  onTap: () => _escolherModo(context, TipoTerco.livre, grupo),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${settings.sequenciaDias} dias seguidos',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium),
                          Text(
                              '${settings.historico.length} terços rezados',
                              style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                    _Semana(cores: cores),
                  ],
                ),
              ),
            ),
          ],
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
    final nome = tipo == TipoTerco.mariano
        ? nomeGrupo(grupo)
        : nomeDevocao(tipo, grupo);
    final indice = p['indice'] as int;
    final total = p['total'] as int;
    final passo = indice + 1;
    final hoje = DateTime.now();
    final quando = inicio.year == hoje.year &&
            inicio.month == hoje.month &&
            inicio.day == hoje.day
        ? 'hoje'
        : 'ontem';
    return '$nome · passo $passo de $total · $quando, $hora';
  }

  /// Pré-requisitos para o volume funcionar com a tela apagada:
  /// permissão de notificações (a notificação "Terço em andamento" é o
  /// que mantém o serviço vivo) e, no modo volume, isenção da
  /// otimização de bateria (sem ela, POCO/Xiaomi mata o serviço com a
  /// tela apagada e as teclas param de chegar).
  Future<void> _prepararTelaApagada(
      BuildContext context, ModoOracao modo) async {
    try {
      final status = await Permission.notification.status;
      if (status.isDenied) {
        await Permission.notification.request();
      }
    } catch (_) {}
    if (modo != ModoOracao.volume) return;
    try {
      if (await VolumeCanal.bateriaIsenta()) return;
    } catch (_) {
      return;
    }
    if (!context.mounted) return;
    final permitir = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rezar com a tela apagada'),
        content: const Text(
            'Para os botões de volume avançarem as contas com a tela '
            'apagada e o celular no bolso, o Android precisa deixar o '
            'Santo Terço rodando em segundo plano. Sem essa permissão, '
            'o celular (principalmente Xiaomi/POCO) encerra o app e o '
            'volume para de funcionar.\n\n'
            'Na próxima tela, toque em "Permitir".'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Agora não')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Permitir')),
        ],
      ),
    );
    if (permitir == true) {
      await VolumeCanal.pedirIsencaoBateria();
    }
  }

  Future<void> _continuar(BuildContext context) async {
    final p = _progresso!;
    final tipo = TipoTerco.values[p['tipo'] as int];
    final modo = ModoOracao.values[p['modo'] as int];
    await _prepararTelaApagada(context, modo);
    if (!context.mounted) return;
    await TercoController.instance.iniciar(
      tipo: tipo,
      grupo: p['grupo'] as String,
      modo: modo,
      continuarDe: p['indice'] as int,
      livreTotal: p['livreTotal'] as int?,
    );
    await VolumeCanal.setAtivo(true);
    await aplicarWakeLock();
    if (!context.mounted) return;
    await Navigator.pushNamed(context, '/terco');
    _carregarProgresso();
    setState(() {});
  }

  Future<void> _escolherModo(
      BuildContext context, TipoTerco tipo, String grupo) async {
    final modo = await showModalBottomSheet<ModoOracao>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _FolhaModo(tipo: tipo, grupo: grupo),
    );
    if (modo == null || !context.mounted) return;
    await _prepararTelaApagada(context, modo);
    if (!context.mounted) return;
    await TercoController.instance
        .iniciar(tipo: tipo, grupo: grupo, modo: modo);
    await VolumeCanal.setAtivo(true);
    await aplicarWakeLock();
    if (!context.mounted) return;
    await Navigator.pushNamed(context, '/terco');
    _carregarProgresso();
    setState(() {});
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

class _DevocaoBotao extends StatelessWidget {
  final String titulo;
  final AppCores cores;
  final VoidCallback onTap;
  const _DevocaoBotao(
      {required this.titulo, required this.cores, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        side: BorderSide(color: cores.borda),
        backgroundColor: cores.superficie,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(
            fontFamily: 'Inter', fontSize: 15, fontWeight: FontWeight.w500),
        foregroundColor: cores.texto,
      ),
      child: Text(titulo, textAlign: TextAlign.center),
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
            // Semana começando no domingo: i=0 domingo.
            final d = hoje.subtract(Duration(days: (hoje.weekday % 7) - i));
            final rezou = settings.rezouNoDia(d);
            final ehHoje = d.year == hoje.year &&
                d.month == hoje.month &&
                d.day == hoje.day;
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
                        style: rezou ? BorderStyle.solid : BorderStyle.solid,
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

class _FolhaModo extends StatefulWidget {
  final TipoTerco tipo;
  final String grupo;
  const _FolhaModo({required this.tipo, required this.grupo});
  @override
  State<_FolhaModo> createState() => _FolhaModoState();
}

class _FolhaModoState extends State<_FolhaModo> {
  late ModoOracao _modo;
  @override
  void initState() {
    super.initState();
    _modo = Settings.instance.modoPadrao;
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final settings = Settings.instance;
    return Container(
      decoration: BoxDecoration(
        color: cores.superficie,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: cores.borda,
                    borderRadius: BorderRadius.circular(2))),
          ),
          const SizedBox(height: 16),
          Text('Escolha do modo',
              style: Theme.of(context).textTheme.headlineMedium),
          Text(nomeDevocao(widget.tipo, widget.grupo),
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Text('Como você quer rezar? Dá para trocar a qualquer momento durante o terço.',
              style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 16),
          _opcao(
            cores,
            modo: ModoOracao.volume,
            titulo: 'Botões de volume',
            selo: 'RECOMENDADO',
            descricao:
                'Volume + avança, volume − volta. Funciona com a tela apagada e o celular no bolso.',
            icone: Icons.volume_up,
          ),
          _opcao(
            cores,
            modo: ModoOracao.toque,
            titulo: 'Toque na tela',
            descricao:
                'Toque em qualquer lugar para avançar, deslize para a direita para voltar. Também aceita o botão do fone.',
            icone: Icons.touch_app,
          ),
          _opcao(
            cores,
            modo: ModoOracao.guiado,
            titulo: 'Guiado pelo som',
            descricao:
                'O app avança sozinho no seu ritmo, com um toque suave a cada conta, sino nas dezenas e narração opcional.',
            icone: Icons.music_note,
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            title: const Text('Vibração nas contas'),
            value: settings.vibracao,
            onChanged: (v) => settings.update(() => settings.vibracao = v),
            contentPadding: EdgeInsets.zero,
          ),
          SwitchListTile(
            title: const Text('Sons das contas'),
            value: settings.sons,
            onChanged: (v) => settings.update(() => settings.sons = v),
            contentPadding: EdgeInsets.zero,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context, _modo),
              child: const Text('Começar'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _opcao(AppCores cores,
      {required ModoOracao modo,
      required String titulo,
      String? selo,
      required String descricao,
      required IconData icone}) {
    final selecionado = _modo == modo;
    return Card(
      color: selecionado ? cores.fundo : cores.superficie,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _modo = modo),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icone, color: cores.primaria),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(titulo,
                            style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 16,
                                fontWeight: FontWeight.w600)),
                        if (selo != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: cores.primaria,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(selo,
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: cores == pergaminho
                                        ? const Color(0xFFF9F5EB)
                                        : const Color(0xFF0F2340))),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(descricao,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              RadioGroup<ModoOracao>(
                groupValue: _modo,
                onChanged: (v) => setState(() => _modo = v!),
                child: Radio<ModoOracao>(
                  value: modo,
                  activeColor: cores.primaria,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
