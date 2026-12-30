import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import '../engine/terco.dart';
import '../hardware/feedback.dart';
import '../main.dart' show aplicarWakeLock;
import '../theme/theme.dart';
import 'widgets/common.dart';

/// Pré-requisitos para o volume funcionar com a tela apagada:
/// permissão de notificações (a notificação "Terço em andamento" é o que
/// mantém o serviço vivo) e, no modo volume, isenção da otimização de
/// bateria (sem ela, POCO/Xiaomi mata o serviço com a tela apagada e as
/// teclas param de chegar).
Future<void> prepararTelaApagada(BuildContext context, ModoOracao modo) async {
  final settings = Settings.instance;
  // Permissão de notificação: pedir só na primeira oração. Quem recusar
  // pode ativar depois nos Ajustes; não repetir o pedido a cada início.
  if (!settings.notificacaoPedida) {
    try {
      final status = await Permission.notification.status;
      if (status.isDenied) {
        await Permission.notification.request();
        // Só marca depois de o pedido ter sido feito de verdade.
        await settings.update(() => settings.notificacaoPedida = true);
      } else if (status.isGranted) {
        await settings.update(() => settings.notificacaoPedida = true);
      }
    } catch (_) {}
  }
  // Alerta de isenção de bateria: só na primeira oração em modo
  // volume (quem estreia no toque/guiado não queima a marca e vê o
  // alerta quando for ao volume), tenha aceitado ou recusado.
  // Depois, só pelos Ajustes.
  if (settings.alertaBateriaMostrado || modo != ModoOracao.volume) return;
  try {
    if (await VolumeCanal.bateriaIsenta()) return;
  } catch (_) {
    return;
  }
  if (!context.mounted) return;
  // Marca só agora, com o alerta prestes a ser exibido.
  await settings.update(() => settings.alertaBateriaMostrado = true);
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
        'Na próxima tela, toque em "Permitir". Se preferir depois, '
        'dá para ativar nos Ajustes, em "Rezar com a tela apagada".',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Agora não'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Permitir'),
        ),
      ],
    ),
  );
  if (permitir == true) {
    await VolumeCanal.pedirIsencaoBateria();
  }
}

/// Começa (ou continua) uma oração e abre a tela do terço.
/// [devocaoId] identifica a devoção para lembrar o último modo usado.
/// Com [direto], começa já no último modo, sem folha de escolha (▶).
Future<void> comecarOracao(
  BuildContext context, {
  required TipoTerco tipo,
  required String grupo,
  String? devocaoId,
  bool direto = false,
  int? continuarDe,
  int? livreTotal,
  ModoOracao? modoFixo,
}) async {
  final settings = Settings.instance;
  // Começar oração nova com progresso guardado apaga o "Continuar":
  // avisar e pedir confirmação em vez de apagar em silêncio.
  if (continuarDe == null) {
    final guardado = await TercoController.progressoSalvo();
    if (guardado != null) {
      if (!context.mounted) return;
      final onde = descricaoOndeParou(
        TipoTerco.values[guardado['tipo'] as int],
        guardado['grupo'] as String,
        guardado['indice'] as int,
        livreTotal: guardado['livreTotal'] as int? ?? 50,
      );
      final comecarNova = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Há uma oração guardada'),
          content: Text(
            'Você parou em: $onde.\n\n'
            'Começar uma oração nova apaga esse progresso guardado. '
            'Para continuar de onde parou, volte e toque em Continuar.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Voltar'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Começar nova'),
            ),
          ],
        ),
      );
      if (comecarNova != true || !context.mounted) return;
    }
  }
  ModoOracao? modo = modoFixo;
  if (modo == null && direto) {
    modo = devocaoId == null
        ? settings.modoPadrao
        : settings.modoDaDevocao(devocaoId);
  }
  if (modo == null) {
    if (!context.mounted) return;
    modo = await showModalBottomSheet<ModoOracao>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FolhaModo(
        tipo: tipo,
        grupo: grupo,
        modoInicial: devocaoId == null
            ? settings.modoPadrao
            : settings.modoDaDevocao(devocaoId),
      ),
    );
    if (modo == null || !context.mounted) return;
  }
  if (devocaoId != null) await settings.lembrarModo(devocaoId, modo);
  if (!context.mounted) return;
  await prepararTelaApagada(context, modo);
  if (!context.mounted) return;
  await TercoController.instance.iniciar(
    tipo: tipo,
    grupo: grupo,
    modo: modo,
    continuarDe: continuarDe,
    livreTotal: livreTotal,
  );
  await VolumeCanal.setAtivo(true);
  await aplicarWakeLock();
  if (!context.mounted) return;
  await Navigator.pushNamed(context, '/terco');
}

/// Folha de escolha do modo (volume / toque / guiado).
class FolhaModo extends StatefulWidget {
  final TipoTerco tipo;
  final String grupo;
  final ModoOracao modoInicial;
  const FolhaModo({
    super.key,
    required this.tipo,
    required this.grupo,
    this.modoInicial = ModoOracao.volume,
  });
  @override
  State<FolhaModo> createState() => _FolhaModoState();
}

class _FolhaModoState extends State<FolhaModo> {
  late ModoOracao _modo;
  @override
  void initState() {
    super.initState();
    _modo = widget.modoInicial;
  }

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final settings = Settings.instance;
    return Material(
      color: cores.superficie,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.92,
        ),
        child: SingleChildScrollView(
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
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Escolha do modo',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Text(
                nomeDevocao(widget.tipo, widget.grupo),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text(
                'Como você quer rezar? Dá para trocar a qualquer momento durante o terço.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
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
              if (widget.tipo == TipoTerco.mariano ||
                  widget.tipo == TipoTerco.rosario3 ||
                  widget.tipo == TipoTerco.rosario4) ...[
                SwitchListTile(
                  title: const Text('Meditação de Montfort'),
                  subtitle: const Text(
                    'Um ponto para meditar em cada conta',
                  ),
                  value: settings.meditacaoMontfort,
                  onChanged: (v) =>
                      settings.update(() => settings.meditacaoMontfort = v),
                  contentPadding: EdgeInsets.zero,
                ),
                SwitchListTile(
                  title: const Text('Mostrar as pinturas'),
                  subtitle: const Text('Uma imagem para cada Ave-Maria'),
                  value: settings.mostrarPinturas,
                  onChanged: (v) =>
                      settings.update(() => settings.mostrarPinturas = v),
                  contentPadding: EdgeInsets.zero,
                ),
              ],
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
        ),
      ),
    );
  }

  Widget _opcao(
    AppCores cores, {
    required ModoOracao modo,
    required String titulo,
    String? selo,
    required String descricao,
    required IconData icone,
  }) {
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
                        Flexible(
                          child: Text(
                            titulo,
                            style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        if (selo != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: cores.primaria,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              selo,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: corSobrePrimaria(cores),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      descricao,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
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
