import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/liturgia.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/theme/theme.dart';
import 'package:santo_terco/ui/screens/historico.dart';
import 'package:santo_terco/ui/screens/home.dart';
import 'package:santo_terco/ui/widgets/common.dart';

/// v1.5.3: "Rezar outro terço" visível no cartão Terço de Hoje e
/// marcação manual "Rezei fora do app" (histórico/sequência/controle).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    Settings.instance.historico = [];
    Settings.instance.diasRezados = [];
    await Settings.instance.load();
    Settings.instance.historico = [];
    Settings.instance.diasRezados = [];
  });

  Widget app(Widget tela) {
    return CoresScope(
      cores: temas[0],
      child: MaterialApp(theme: temaApp(0, 1), home: tela),
    );
  }

  void telaDeCelular(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  test('JSON antigo do histórico (sem campo manual) continua carregando',
      () {
    final antigo = HistoricoItem.fromJson({
      'data': '2026-12-20T19:30:00.000',
      'devocao': 'Mistérios Gozosos',
      'duracaoSegundos': 1200,
      'tercos': 1,
    });
    expect(antigo.manual, isFalse);
    expect(antigo.duracaoSegundos, 1200);

    final manual = HistoricoItem(
      data: DateTime(2026, 12, 29, 20),
      devocao: 'Rosário completo (3 terços)',
      duracaoSegundos: 0,
      tercos: 3,
      manual: true,
    );
    final volta = HistoricoItem.fromJson(manual.toJson());
    expect(volta.manual, isTrue);
    expect(volta.tercos, 3);
    expect(volta.duracaoSegundos, 0);
  });

  test('marcação manual: hoje/ontem, sequência, total, apagar, persistir',
      () async {
    final s = Settings.instance;
    final hoje = DateTime.now();
    final ontem = hoje.subtract(const Duration(days: 1));

    final itemOntem = await s.registrarManual(
      devocao: 'Rosário completo (3 terços)',
      dia: ontem,
      tercos: 3,
    );
    expect(itemOntem.manual, isTrue);
    expect(itemOntem.duracaoSegundos, 0); // sem duração inventada
    expect(itemOntem.data.day, ontem.day);
    expect(s.totalTercos, 3); // Rosário conta 3
    expect(s.rezouNoDia(ontem), isTrue);
    expect(s.sequenciaDias, 1);

    final itemHoje = await s.registrarManual(
      devocao: 'Mistérios Gozosos',
      dia: hoje,
    );
    expect(s.totalTercos, 4);
    expect(s.sequenciaDias, 2);
    expect(s.jaMarcouManual(devocao: 'Mistérios Gozosos', dia: hoje), isTrue);
    expect(
      s.jaMarcouManual(devocao: 'Divina Misericórdia', dia: hoje),
      isFalse,
    );

    // Persistiu: recarregar do SharedPreferences mantém a marcação.
    s.historico = [];
    s.diasRezados = [];
    await s.load();
    expect(s.historico.length, 2);
    expect(s.historico.every((h) => h.manual), isTrue);
    expect(s.totalTercos, 4);

    // Apagar a de hoje: total e dia saem, ontem fica.
    final recarregadoHoje = s.historico.firstWhere(
      (h) => h.devocao == 'Mistérios Gozosos',
    );
    await s.removerHistoricoItem(recarregadoHoje);
    expect(s.totalTercos, 3);
    expect(s.rezouNoDia(hoje), isFalse);
    expect(s.rezouNoDia(ontem), isTrue);
    expect(s.sequenciaDias, 1);
    expect(itemHoje.manual, isTrue);

    // Restaurar (desfazer do apagar) recoloca igual.
    await s.restaurarHistoricoItem(recarregadoHoje);
    expect(s.totalTercos, 4);
    expect(s.rezouNoDia(hoje), isTrue);
  });

  testWidgets('home: botões visíveis e folha de outro terço segue o fluxo',
      (tester) async {
    telaDeCelular(tester);
    await tester.pumpWidget(app(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('TERÇO DE HOJE'), findsOneWidget);
    expect(find.text('Começar a rezar'), findsOneWidget);
    expect(find.text('Rezar outro terço'), findsOneWidget);
    expect(find.text('Rezei fora do app'), findsOneWidget);
    // O cartão escondido de baixo saiu (redundante).
    expect(find.text('Trocar os mistérios'), findsNothing);

    await tester.ensureVisible(find.text('Rezar outro terço'));
    await tester.tap(find.text('Rezar outro terço'));
    await tester.pumpAndSettle();

    for (final g in ['Gozosos', 'Luminosos', 'Dolorosos', 'Gloriosos']) {
      expect(find.text('Mistérios $g'), findsWidgets);
    }
    expect(find.textContaining('Terço de hoje ·'), findsOneWidget);

    // Escolher um grupo que não é o de hoje abre a folha de modo
    // daquele grupo (fluxo normal, sem voltar ao do dia).
    final grupoHoje = grupoDoDia(DateTime.now());
    final outro = grupoHoje == 'gloriosos' ? 'gozosos' : 'gloriosos';
    await tester.tap(find.text('Mistérios ${nomeGrupoPt(outro)}').last);
    await tester.pumpAndSettle();
    expect(find.text('Escolha do modo'), findsOneWidget);
    expect(find.text('Mistérios ${nomeGrupoPt(outro)}'), findsWidgets);
  });

  testWidgets('marcar fora do app pela home, desfazer e duplicada',
      (tester) async {
    telaDeCelular(tester);
    await tester.pumpWidget(app(const HomeScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    Future<void> abrirFolhaEMarcar() async {
      await tester.ensureVisible(find.text('Rezei fora do app'));
      await tester.tap(find.text('Rezei fora do app'));
      await tester.pumpAndSettle();
      expect(find.text('Marcar como rezado'), findsOneWidget);
      expect(find.text('Hoje'), findsOneWidget);
      expect(find.text('Ontem'), findsOneWidget);
      expect(find.textContaining('(terço de hoje)'), findsOneWidget);
      await tester.tap(find.text('Marcar como rezado'));
      // Espera a folha fechar e o snackbar entrar (animação completa).
      await tester.pumpAndSettle();
    }

    await abrirFolhaEMarcar();
    expect(Settings.instance.historico.length, 1);
    expect(Settings.instance.historico.single.manual, isTrue);
    expect(Settings.instance.totalTercos, 1);
    expect(find.textContaining('(fora do app)'), findsOneWidget);

    // Desfazer pelo snackbar apaga a marcação.
    await tester.tap(find.text('Desfazer'));
    await tester.pumpAndSettle();
    expect(Settings.instance.historico, isEmpty);
    expect(Settings.instance.totalTercos, 0);

    // Marcar de novo e tentar duplicar: pede confirmação.
    await abrirFolhaEMarcar();
    expect(Settings.instance.historico.length, 1);
    await tester.pump(const Duration(seconds: 5)); // snackbar some
    await abrirFolhaEMarcar();
    expect(find.text('Já marcado'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(Settings.instance.historico.length, 1);
  });

  testWidgets('histórico mostra "fora do app" e apaga a marcação',
      (tester) async {
    telaDeCelular(tester);
    await Settings.instance.registrarManual(
      devocao: 'Rosário completo (4 terços)',
      dia: DateTime.now(),
      tercos: 4,
    );
    await tester.pumpWidget(app(const HistoricoScreen()));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('Rosário completo (4 terços)'), findsOneWidget);
    expect(find.textContaining('fora do app · vale 4 terços'), findsOneWidget);
    // Sem duração inventada (nada de "0 min 0 s").
    expect(find.textContaining('0 min'), findsNothing);

    await tester.tap(find.byTooltip('Apagar marcação'));
    await tester.pumpAndSettle();
    expect(find.text('Apagar marcação?'), findsOneWidget);
    await tester.tap(find.text('Apagar'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(Settings.instance.historico, isEmpty);
    expect(Settings.instance.totalTercos, 0);
  });
}
