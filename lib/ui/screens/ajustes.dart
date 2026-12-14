import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../engine/terco.dart';
import '../../hardware/feedback.dart';
import '../../theme/theme.dart';
import '../widgets/common.dart';

class AjustesScreen extends StatefulWidget {
  const AjustesScreen({super.key});
  @override
  State<AjustesScreen> createState() => _AjustesScreenState();
}

class _AjustesScreenState extends State<AjustesScreen> {
  bool _bateriaIsenta = false;
  String? _versao;

  @override
  void initState() {
    super.initState();
    VolumeCanal.bateriaIsenta().then((v) {
      if (mounted) setState(() => _bateriaIsenta = v);
    });
    VolumeCanal.versaoApp().then((v) {
      if (mounted) setState(() => _versao = v);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final s = Settings.instance;
    return Scaffold(
      appBar: AppBar(title: const Text('AJUSTES')),
      body: AnimatedBuilder(
        animation: s,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            _grupo(context, 'ORAÇÃO', [
              ListTile(
                title: const Text('Modo padrão'),
                trailing: Text(nomeModo(s.modoPadrao)),
                onTap: () => _escolherModoPadrao(context),
              ),
              ListTile(
                title: const Text('Ritmo do modo guiado'),
                trailing: Text('${s.ritmoSegundos} s/conta'),
                onTap: () => _escolherRitmo(context),
              ),
              SwitchListTile(
                title: const Text('Narração das orações'),
                subtitle: const Text('Voz do Android, em português'),
                value: s.narracao,
                onChanged: (v) => s.update(() => s.narracao = v),
              ),
              ListTile(
                title: const Text('Velocidade da narração'),
                trailing: Text('${s.velocidadeNaracao.toStringAsFixed(1)}×'),
                onTap: () => _escolherVelocidade(context),
              ),
              SwitchListTile(
                title: const Text('Domingos seguem o tempo litúrgico'),
                subtitle: const Text(
                  'Gozosos no Advento e no Natal; Dolorosos na Quaresma',
                ),
                value: s.domingosPeloTempo,
                onChanged: (v) => s.update(() => s.domingosPeloTempo = v),
              ),
              ListTile(
                title: const Text('Rezar com a tela apagada'),
                subtitle: Text(
                  _bateriaIsenta
                      ? 'Permitido ✓'
                      : 'Toque para pedir a isenção de bateria',
                ),
                trailing: Icon(
                  _bateriaIsenta ? Icons.check_circle : Icons.warning,
                  color: _bateriaIsenta
                      ? Colors.green
                      : cores.douradoTextoPequeno,
                ),
                onTap: () async {
                  await VolumeCanal.pedirIsencaoBateria();
                  final v = await VolumeCanal.bateriaIsenta();
                  if (mounted) setState(() => _bateriaIsenta = v);
                },
              ),
              ListTile(
                title: const Text('Notificações'),
                subtitle: const Text(
                  'Necessária para a notificação "Terço em andamento" '
                  'e para o volume com a tela apagada',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () async {
                  final status = await Permission.notification.request();
                  if (!status.isGranted) await openAppSettings();
                },
              ),
            ]),
            _grupo(context, 'ROSÁRIO MEDITADO', [
              SwitchListTile(
                title: const Text('Meditação de Montfort'),
                subtitle: const Text(
                  'Um ponto de meditação em cada conta do terço',
                ),
                value: s.meditacaoMontfort,
                onChanged: (v) => s.update(() => s.meditacaoMontfort = v),
              ),
              SwitchListTile(
                title: const Text('Mostrar as pinturas'),
                subtitle: const Text('Uma imagem para cada Ave-Maria'),
                value: s.mostrarPinturas,
                onChanged: (v) => s.update(() => s.mostrarPinturas = v),
              ),
              SwitchListTile(
                title: const Text('Ler a meditação no modo guiado'),
                subtitle: const Text(
                  'A narração lê o ponto antes de cada conta',
                ),
                value: s.lerMeditacaoGuiado,
                onChanged: (v) => s.update(() => s.lerMeditacaoGuiado = v),
              ),
              ListTile(
                title: const Text('Sobre os textos de Montfort'),
                subtitle: const Text(
                  'Origem dos pontos e a observação dos Luminosos',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _sobreMontfort(context),
              ),
            ]),
            _grupo(context, 'TELEVISÃO', [
              ListTile(
                title: const Text('Conectar à TV'),
                subtitle: const Text(
                  'A TV apresenta a pintura e as contas; a tela do '
                  'celular pode apagar. Na TV, abra '
                  'ederdandan.github.io/santo-terco',
                ),
                trailing: const Icon(Icons.tv),
                onTap: () => Navigator.pushNamed(context, '/conectar-tv'),
              ),
            ]),
            _grupo(context, 'IMAGENS', [
              ListTile(
                title: const Text('Galeria de imagens'),
                subtitle: const Text(
                  'Imagens do app e as suas. As do app não podem ser '
                  'deletadas; as suas, sim.',
                ),
                trailing: const Icon(Icons.photo_library),
                onTap: () => Navigator.pushNamed(context, '/galeria'),
              ),
              SwitchListTile(
                title: const Text('Minhas imagens na oração'),
                subtitle: const Text(
                  'Inclui as suas imagens na rotação durante as dezenas',
                ),
                value: s.incluirMinhasImagens,
                onChanged: (v) => s.update(() => s.incluirMinhasImagens = v),
              ),
              ListTile(
                title: const Text('Imagens por dezena'),
                subtitle: const Text(
                  '10 pinturas por mistério, uma para cada Ave-Maria',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pushNamed(context, '/galeria'),
              ),
            ]),
            _grupo(context, 'SENTIR AS CONTAS', [
              SwitchListTile(
                title: const Text('Vibração'),
                value: s.vibracao,
                onChanged: (v) => s.update(() => s.vibracao = v),
              ),
              SwitchListTile(
                title: const Text('Sons das contas e sino'),
                value: s.sons,
                onChanged: (v) => s.update(() => s.sons = v),
              ),
            ]),
            _grupo(context, 'TERÇO LIVRE', [
              ListTile(
                title: const Text('Contas do Terço Livre'),
                trailing: Text('${s.tercoLivreN}'),
                onTap: () => _escolherLivre(context),
              ),
            ]),
            _grupo(context, 'APARÊNCIA', [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: List.generate(3, (i) {
                    final sel = s.tema == i;
                    final tc = temas[i];
                    return Expanded(
                      child: Semantics(
                        button: true,
                        selected: sel,
                        label: 'Tema ${nomesTemas[i]}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => s.update(() => s.tema = i),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 72),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: tc.fundo,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: sel ? cores.primaria : cores.borda,
                                width: sel ? 2 : 1,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Aa',
                                  style: TextStyle(
                                    fontFamily: 'Cormorant Garamond',
                                    fontSize: 20,
                                    color: tc.texto,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  nomesTemas[i],
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: tc.textoSecundario,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
              Row(
                children: [
                  const Expanded(child: Text('Tamanho do texto')),
                  const SizedBox(width: 8),
                  _tamanhoBotao(context, 'A−', 0),
                  const SizedBox(width: 8),
                  _tamanhoBotao(context, 'A', 1),
                  const SizedBox(width: 8),
                  _tamanhoBotao(context, 'A+', 2),
                ],
              ),
            ]),
            const SizedBox(height: 16),
            Text(
              '${_versao == null ? 'Santo Terço' : 'Santo Terço v$_versao'} · '
              'Reze 100% offline, sem conta. A internet só é usada se você '
              'conectar à TV.\n'
              'Imagens: pinturas em domínio público (Wikimedia Commons).\n'
              'Em aparelhos Xiaomi e alguns Samsung, a economia de bateria pode interromper o terço com a tela apagada — peça a isenção acima.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _tamanhoBotao(BuildContext context, String rotulo, int valor) {
    final s = Settings.instance;
    final sel = s.tamanhoTexto == valor;
    return OutlinedButton(
      onPressed: () => s.update(() => s.tamanhoTexto = valor),
      style: OutlinedButton.styleFrom(
        backgroundColor: sel ? coresDe(context).primaria : null,
        foregroundColor: sel
            ? corSobrePrimaria(coresDe(context))
            : coresDe(context).texto,
        minimumSize: const Size(48, 44),
        padding: EdgeInsets.zero,
      ),
      child: Text(rotulo),
    );
  }

  Widget _grupo(BuildContext context, String titulo, List<Widget> filhos) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(titulo, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 8),
        Card(child: Column(children: filhos)),
      ],
    );
  }

  Future<void> _escolherModoPadrao(BuildContext context) async {
    final s = Settings.instance;
    final v = await showDialog<ModoOracao>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Modo padrão'),
        children: [
          for (final m in ModoOracao.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, m),
              child: Text(nomeModo(m)),
            ),
        ],
      ),
    );
    if (v != null) s.update(() => s.modoPadrao = v);
  }

  Future<void> _escolherRitmo(BuildContext context) async {
    final s = Settings.instance;
    var valor = s.ritmoSegundos.toDouble();
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ritmo do modo guiado'),
        content: StatefulBuilder(
          builder: (ctx, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Slider(
                value: valor,
                min: 8,
                max: 40,
                divisions: 32,
                label: '${valor.round()} s',
                onChanged: (x) => setState(() => valor = x),
              ),
              Text('${valor.round()} segundos por Ave-Maria'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, valor),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (v != null) s.update(() => s.ritmoSegundos = v.round());
  }

  Future<void> _escolherVelocidade(BuildContext context) async {
    final s = Settings.instance;
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Velocidade da narração'),
        children: [
          for (final x in [0.8, 1.0, 1.2])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, x),
              child: Text('${x.toStringAsFixed(1)}×'),
            ),
        ],
      ),
    );
    if (v != null) s.update(() => s.velocidadeNaracao = v);
  }

  Future<void> _escolherLivre(BuildContext context) async {
    final s = Settings.instance;
    final v = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Contas do Terço Livre'),
        children: [
          for (final n in [10, 20, 33, 50, 100])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, n),
              child: Text('$n contas'),
            ),
        ],
      ),
    );
    if (v != null) s.update(() => s.tercoLivreN = v);
  }
}


Future<void> _sobreMontfort(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Sobre os textos'),
      content: const SingleChildScrollView(
        child: Text(
          'São Luís Maria Grignion de Montfort (1673–1716) deixou um '
          'ponto de meditação para cada Pai-Nosso e cada Ave-Maria dos '
          '15 mistérios tradicionais — Gozosos, Dolorosos e Gloriosos — '
          'além do Credo e das contas iniciais. São esses os textos '
          'mostrados no app, conferidos em fonte pública do Rosário '
          'Meditado de Montfort.\n\n'
          'Os Mistérios Luminosos não constam do texto original de '
          'Montfort. São Jorge Preca (Malta, 1880–1962) propôs '
          '"mistérios de luz" em 1957, com uma lista um pouco diferente '
          'e reflexões breves por mistério. São João Paulo II propôs os '
          'Mistérios Luminosos em 2002, na carta Rosarium Virginis '
          'Mariae (n. 21), com uma meditação breve por mistério e a '
          'recomendação de ler a passagem do Evangelho e fazer silêncio '
          '— sem pontos conta a conta.\n\n'
          'Por isso, os pontos conta a conta dos Luminosos mostrados '
          'neste app foram criados por IA, no espírito e no estilo de '
          'Montfort, a partir das passagens do Evangelho. Não são '
          'textos de Montfort nem de nenhum papa ou santo, e vêm '
          'marcados como "criada por IA" onde aparecem.',
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Entendi'),
        ),
      ],
    ),
  );
}
