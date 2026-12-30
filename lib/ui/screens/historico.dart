import 'package:flutter/material.dart';
import '../../engine/terco.dart';
import '../widgets/common.dart';

/// Histórico com calendário mensal dos dias rezados.
class HistoricoScreen extends StatefulWidget {
  const HistoricoScreen({super.key});
  @override
  State<HistoricoScreen> createState() => _HistoricoScreenState();
}

class _HistoricoScreenState extends State<HistoricoScreen> {
  DateTime _mes = DateTime(DateTime.now().year, DateTime.now().month, 1);

  @override
  Widget build(BuildContext context) {
    final cores = coresDe(context);
    final s = Settings.instance;
    final diasNoMes = DateTime(_mes.year, _mes.month + 1, 0).day;
    final primeiroDiaSemana = DateTime(_mes.year, _mes.month, 1).weekday % 7;
    final itensDoMes =
        s.historico
            .where(
              (h) => h.data.year == _mes.year && h.data.month == _mes.month,
            )
            .toList()
          ..sort((a, b) => b.data.compareTo(a.data));
    const meses = [
      'janeiro',
      'fevereiro',
      'março',
      'abril',
      'maio',
      'junho',
      'julho',
      'agosto',
      'setembro',
      'outubro',
      'novembro',
      'dezembro',
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('HISTÓRICO')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                tooltip: 'Mês anterior',
                onPressed: () => setState(
                  () => _mes = DateTime(_mes.year, _mes.month - 1, 1),
                ),
              ),
              Expanded(
                child: Text(
                  '${meses[_mes.month - 1]} de ${_mes.year}',
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                tooltip: 'Mês seguinte',
                onPressed:
                    (_mes.year == DateTime.now().year &&
                        _mes.month == DateTime.now().month)
                    ? null
                    : () => setState(
                        () => _mes = DateTime(_mes.year, _mes.month + 1, 1),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final letra in const ['D', 'S', 'T', 'Q', 'Q', 'S', 'S'])
                Expanded(
                  child: Text(
                    letra,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: cores.textoSecundario,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
            ),
            itemCount: primeiroDiaSemana + diasNoMes,
            itemBuilder: (ctx, i) {
              if (i < primeiroDiaSemana) return const SizedBox.shrink();
              final dia = i - primeiroDiaSemana + 1;
              final data = DateTime(_mes.year, _mes.month, dia);
              final rezou = s.rezouNoDia(data);
              final hoje = DateTime.now();
              final ehHoje =
                  data.year == hoje.year &&
                  data.month == hoje.month &&
                  data.day == hoje.day;
              return Center(
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rezou ? cores.dourado : Colors.transparent,
                    border: Border.all(
                      color: ehHoje ? cores.primaria : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    '$dia',
                    style: TextStyle(
                      color: rezou ? cores.fundo : cores.texto,
                      fontWeight: ehHoje ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          CartaoSequencia(
            diasSeguidos: s.sequenciaDias,
            totalTercos: s.totalTercos,
            rezouNoDia: s.rezouNoDia,
            cores: cores,
          ),
          const SizedBox(height: 16),
          if (itensDoMes.isEmpty)
            Text(
              'Nenhum terço registrado neste mês.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          for (final h in itensDoMes)
            Card(
              child: ListTile(
                leading: Icon(Icons.check_circle, color: cores.dourado),
                title: Text(h.devocao),
                subtitle: Text(
                  h.manual
                      ? '${h.data.day}/${h.data.month}/${h.data.year} · fora do app'
                            '${h.tercos > 1 ? ' · vale ${h.tercos} terços' : ''}'
                      : '${h.data.day}/${h.data.month}/${h.data.year} · ${h.duracaoSegundos ~/ 60} min ${h.duracaoSegundos % 60} s',
                ),
                // Marcação manual dá para apagar (marcou errado).
                trailing: h.manual
                    ? IconButton(
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Apagar marcação',
                        onPressed: () => _apagarManual(h),
                      )
                    : null,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _apagarManual(HistoricoItem h) async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Apagar marcação?'),
        content: Text(
          '"${h.devocao}" de ${h.data.day}/${h.data.month}/${h.data.year} '
          '(fora do app) sai do histórico e da sequência.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apagar'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await Settings.instance.removerHistoricoItem(h);
    if (mounted) setState(() {});
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Marcação apagada.'),
        action: SnackBarAction(
          label: 'Desfazer',
          onPressed: () async {
            await Settings.instance.restaurarHistoricoItem(h);
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }
}
