import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/theme/theme.dart';
import 'package:santo_terco/ui/screens/galeria.dart';
import 'package:santo_terco/ui/widgets/common.dart';

/// Galeria com grupos que abrem e fecham (v1.2.1): abre recolhida,
/// só "Minhas imagens" aberta; dois níveis; abrir/fechar tudo;
/// estado persistido; grupo fechado não constrói miniatura.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
    await Settings.instance.load();
  });

  Widget app() => CoresScope(
    cores: pergaminho,
    child: MaterialApp(theme: temaApp(0, 1), home: const GaleriaScreen()),
  );

  void tela(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('abre recolhida: só Minhas imagens aberta, sem miniaturas', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tela(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('Minhas imagens'), findsOneWidget);
    expect(find.text('Adicionar imagem'), findsOneWidget);
    for (final conjunto in [
      'Mistérios Gozosos',
      'Mistérios Luminosos',
      'Mistérios Dolorosos',
      'Mistérios Gloriosos',
      'Divina Misericórdia',
      'Devoções',
    ]) {
      expect(find.text(conjunto), findsOneWidget, reason: conjunto);
    }
    expect(find.textContaining('pinturas do app'), findsOneWidget);
    // Nenhum mistério nem miniatura construídos com tudo fechado.
    expect(find.textContaining('mistério ·'), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('conjunto abre os 5 mistérios; mistério abre as 10 pinturas', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tela(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mistérios Gozosos'));
    await tester.pumpAndSettle();
    expect(find.textContaining('1º mistério'), findsOneWidget);
    expect(find.textContaining('5º mistério'), findsOneWidget);
    // Mistérios ainda fechados: nenhuma miniatura.
    expect(find.byType(Image), findsNothing);

    await tester.tap(find.textContaining('1º mistério'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNWidgets(10));

    // Tocar de novo fecha o mistério.
    await tester.tap(find.textContaining('1º mistério'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fechar tudo recolhe; estado persiste ao reabrir', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tela(tester);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Mistérios Gozosos'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('1º mistério'));
    await tester.pumpAndSettle();
    expect(find.byType(Image), findsNWidgets(10));

    // Sai e volta: o que estava aberto continua aberto.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.textContaining('1º mistério'), findsOneWidget);
    expect(find.byType(Image), findsNWidgets(10));

    await tester.tap(find.text('Fechar tudo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('mistério ·'), findsNothing);
    expect(find.byType(Image), findsNothing);
    expect(find.text('Adicionar imagem'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
