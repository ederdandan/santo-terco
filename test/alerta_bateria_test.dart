import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/theme/theme.dart';
import 'package:santo_terco/ui/iniciar.dart';
import 'package:santo_terco/ui/screens/ajustes.dart';
import 'package:santo_terco/ui/widgets/common.dart';

/// v1.5.2: o alerta "Rezar com a tela apagada" aparecia em todo início
/// de oração. Agora só na primeira, aceitando ou recusando; depois,
/// só pelo item nos Ajustes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const canal = MethodChannel('santo_terco/volume');
  var isenta = false;
  var pedidos = 0;

  setUp(() async {
    modoTeste = ModoOracao.volume;
    isenta = false;
    pedidos = 0;
    SharedPreferences.setMockInitialValues({});
    Settings.instance.alertaBateriaMostrado = false;
    Settings.instance.notificacaoPedida = false;
    await Settings.instance.load();
    // Notificação já concedida, para o teste focar no alerta de bateria.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/permissions/methods'),
          (call) async => 1, // PermissionStatus.granted
        );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, (call) async {
          switch (call.method) {
            case 'bateriaIsenta':
              return isenta;
            case 'pedirIsencaoBateria':
              pedidos++;
              return null;
            default:
              return null;
          }
        });
  });

  var modoTeste = ModoOracao.volume;

  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(
      CoresScope(
        cores: temas[0],
        child: MaterialApp(
          theme: temaApp(0, 1),
          home: Scaffold(
            body: Builder(
              builder: (ctx) => TextButton(
                onPressed: () =>
                    prepararTelaApagada(ctx, modoTeste),
                child: const Text('começar'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> comecar(WidgetTester tester) async {
    await tester.tap(find.text('começar'));
    await tester.pump();
    await tester.pumpAndSettle();
  }

  testWidgets('primeira oração mostra; recusando, a segunda não mostra',
      (tester) async {
    await abrir(tester);
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsOneWidget);
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
    expect(find.text('Rezar com a tela apagada'), findsNothing);
    expect(pedidos, 0);

    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsNothing);

    // A marca ficou persistida nas preferências.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('alertaBateriaMostrado'), isTrue);
  });

  testWidgets('aceitando, pede a isenção uma vez e não repete o alerta',
      (tester) async {
    await abrir(tester);
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsOneWidget);
    await tester.tap(find.text('Permitir'));
    await tester.pumpAndSettle();
    expect(pedidos, 1);

    // Mesmo se a isenção não tiver sido concedida no Android,
    // o alerta não volta.
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsNothing);
    expect(pedidos, 1);
  });

  testWidgets('isenção já concedida: alerta nunca aparece', (tester) async {
    isenta = true;
    await abrir(tester);
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsNothing);
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsNothing);
  });

  testWidgets('Ajustes continuam permitindo pedir a isenção',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      CoresScope(
        cores: temas[0],
        child: MaterialApp(theme: temaApp(0, 1), home: const AjustesScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Rezar com a tela apagada'), findsOneWidget);
    expect(
      find.text('Toque para pedir a isenção de bateria'),
      findsOneWidget,
    );
    await tester.tap(find.text('Rezar com a tela apagada'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(pedidos, 1);
  });

  testWidgets('estreia no toque/guiado não queima; volume depois mostra',
      (tester) async {
    await abrir(tester);
    modoTeste = ModoOracao.toque;
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsNothing);
    modoTeste = ModoOracao.guiado;
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsNothing);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('alertaBateriaMostrado'), isNot(isTrue));

    modoTeste = ModoOracao.volume;
    await comecar(tester);
    expect(find.text('Rezar com a tela apagada'), findsOneWidget);
    await tester.tap(find.text('Agora não'));
    await tester.pumpAndSettle();
  });
}
