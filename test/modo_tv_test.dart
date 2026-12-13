import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/theme/theme.dart';
import 'package:santo_terco/ui/screens/conclusao.dart';
import 'package:santo_terco/ui/screens/prayer.dart';
import 'package:santo_terco/ui/widgets/common.dart';

/// Modo TV v1.3.0: apresentação horizontal em tela cheia, foto trocando
/// junto com cada Ave-Maria avançada/voltada, sem overflow em 844×390.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
    await Settings.instance.load();
  });

  Widget app(Widget tela) {
    return CoresScope(
      cores: temas[0],
      child: MaterialApp(theme: temaApp(0, 1), home: tela),
    );
  }

  Future<void> horizontal(WidgetTester tester) async {
    tester.view.physicalSize = const Size(844, 390);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  testWidgets('modo TV: anúncio, Ave-Maria e abertura sem overflow', (
    tester,
  ) async {
    await horizontal(tester);
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    c.tv = true;

    c.indice = 0; // abertura, sem pintura da dezena
    await tester.pumpWidget(app(const PrayerScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull, reason: 'TV abertura');
    expect(find.byType(Medalhao), findsOneWidget);

    c.indice = 8; // anúncio do 1º mistério
    c.notifyListeners();
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull, reason: 'TV anúncio');
    expect(find.textContaining('1º MISTÉRIO'), findsOneWidget);

    c.indice = 12; // Ave-Maria no meio da dezena
    c.notifyListeners();
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull, reason: 'TV ave-maria');
    expect(find.textContaining('de 10'), findsWidgets);
    c.tv = false;
  });

  testWidgets('modo TV: avançar e voltar trocam a foto junto com a conta', (
    tester,
  ) async {
    await horizontal(tester);
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    c.tv = true;
    c.indice = 9; // 1ª Ave-Maria da 1ª dezena
    final foto1 = c.imagemAtual()!.arquivo;
    await tester.pumpWidget(app(const PrayerScreen()));
    await tester.pump(const Duration(milliseconds: 100));

    // Toque na metade direita avança a conta e a foto junto.
    await tester.tapAt(const Offset(720, 195));
    await tester.pump(const Duration(milliseconds: 700));
    expect(c.indice, 10);
    expect(c.passoAtual.conta, 2);
    expect(c.imagemAtual()!.arquivo, isNot(foto1));
    expect(find.textContaining('2 de 10'), findsWidgets);
    final foto2 = c.imagemAtual()!.arquivo;

    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.tapAt(const Offset(720, 195));
    await tester.pump(const Duration(milliseconds: 700));
    expect(c.passoAtual.conta, 3);
    expect(c.imagemAtual()!.arquivo, isNot(foto2));

    // Toque na metade esquerda volta a conta e a foto.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.tapAt(const Offset(120, 195));
    await tester.pump(const Duration(milliseconds: 700));
    expect(c.passoAtual.conta, 2);
    expect(c.imagemAtual()!.arquivo, foto2);
    expect(tester.takeException(), isNull);
    c.tv = false;
  });

  testWidgets('modo TV: devoção sem pintura e conclusão sem overflow', (
    tester,
  ) async {
    await horizontal(tester);
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.saoMiguel,
      grupo: '',
      modo: ModoOracao.volume,
    );
    c.tv = true;
    c.indice = 2;
    await tester.pumpWidget(app(const PrayerScreen()));
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull, reason: 'TV são miguel');

    await c.iniciar(
      tipo: TipoTerco.livre,
      grupo: '',
      modo: ModoOracao.toque,
      livreTotal: 50,
    );
    c.tv = true;
    c.indice = 20;
    c.notifyListeners();
    await tester.pump(const Duration(milliseconds: 700));
    expect(tester.takeException(), isNull, reason: 'TV terço livre');
    c.tv = false;

    await tester.pumpWidget(app(const ConclusaoScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull, reason: 'conclusão horizontal');
  });

  testWidgets('modo TV: sair pelo botão restaura o estado', (tester) async {
    await horizontal(tester);
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    c.tv = true;
    c.indice = 12;
    await tester.pumpWidget(app(const PrayerScreen()));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byIcon(Icons.close), findsOneWidget);

    await tester.tap(find.byIcon(Icons.close));
    await tester.pump(const Duration(milliseconds: 300));
    expect(c.tv, isFalse);
    // Voltou para a tela de oração normal, com o botão de entrar no TV.
    expect(find.byIcon(Icons.tv), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('modo TV: concluir/sair/encerrar desligam o estado TV', () async {
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    c.tv = true;
    await c.sairESalvar();
    expect(c.tv, isFalse);

    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    c.tv = true;
    await c.encerrarSemConcluir();
    expect(c.tv, isFalse);
  });
}
