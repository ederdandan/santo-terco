import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/theme/theme.dart';
import 'package:santo_terco/ui/screens/ajustes.dart';
import 'package:santo_terco/ui/widgets/common.dart';

/// v1.5.1: os Ajustes mostravam "v1.3.0" fixo num APK 1.5.0. A versão
/// exibida vem do pacote instalado (canal nativo); se a leitura falhar,
/// mostra só "Santo Terço", nunca um número errado.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const canal = MethodChannel('santo_terco/volume');

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Settings.instance.load();
  });

  void mockCanal({String? versao}) {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(canal, (call) async {
          switch (call.method) {
            case 'versaoApp':
              return versao;
            case 'bateriaIsenta':
              return true;
            default:
              return null;
          }
        });
  }

  Future<void> abrirAjustesAteORodape(WidgetTester tester) async {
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
    final rolavel = find.byType(Scrollable).first;
    for (var i = 0; i < 8; i++) {
      await tester.drag(rolavel, const Offset(0, -600));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  }

  testWidgets('rodapé mostra a versão lida do pacote instalado',
      (tester) async {
    mockCanal(versao: '9.9.9');
    await abrirAjustesAteORodape(tester);
    expect(find.textContaining('Santo Terço v9.9.9'), findsOneWidget);
    expect(find.textContaining('v1.3.0'), findsNothing);
    expect(find.textContaining('A internet só é usada se você conectar à TV'),
        findsOneWidget);
  });

  testWidgets('sem leitura da versão, rodapé não inventa número',
      (tester) async {
    mockCanal(versao: null);
    await abrirAjustesAteORodape(tester);
    expect(find.textContaining('Santo Terço · Reze 100% offline'),
        findsOneWidget);
    expect(find.textContaining(RegExp(r'Santo Terço v\d')), findsNothing);
  });

  test('nenhum texto visível em lib/ ou docs/ tem versão fixa', () {
    final padrao = RegExp(r'v\d+\.\d+\.\d+');
    final ofensores = <String>[];
    for (final dir in ['lib', 'docs']) {
      for (final e in Directory(dir).listSync(recursive: true)) {
        if (e is! File) continue;
        if (!RegExp(r'\.(dart|html|js)$').hasMatch(e.path)) continue;
        for (final linha in e.readAsLinesSync()) {
          final t = linha.trim();
          if (t.startsWith('//') || t.startsWith('///')) continue;
          if (padrao.hasMatch(linha)) ofensores.add('${e.path}: $t');
        }
      }
    }
    expect(ofensores, isEmpty, reason: ofensores.join('\n'));
  });
}
