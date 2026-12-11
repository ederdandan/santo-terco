import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/main.dart';

/// Simulação da abertura do app (v1.0.3, tela preta).
///
/// O que estes testes provam: a primeira tela é visível (carregamento),
/// a tela inicial aparece depois de carregar os dados reais, falha
/// essencial vira tela de erro fotografável e recurso opcional travado
/// ou falhando não bloqueia a entrada.
/// O que NÃO provam: comportamento em aparelho real (plugins nativos,
/// AudioService, TTS, volume com tela apagada) — isso só o Eder valida.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  void telaDeCelular(WidgetTester tester) {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  test('Repository.load() parseia os JSON reais dos assets', () async {
    await Repository.instance.load();
    expect(Repository.instance.oracoes.length, 42);
    expect(Repository.instance.oracoes['ave_maria']?.texto, isNotEmpty);
    expect(Repository.instance.misterios.length, 20);
    expect(Repository.instance.misteriosDoGrupo('luminosos').length, 5);
    expect(Repository.instance.imagensDe('lum_1').length, 10);
  });

  testWidgets('abertura: carregamento visível, depois a tela inicial',
      (tester) async {
    telaDeCelular(tester);
    await tester.pumpWidget(SantoTercoApp(
      inicializar: (avisos) async {
        await Repository.instance.load();
        await Settings.instance.load();
      },
    ));
    // Primeiro frame: nunca tela preta muda.
    expect(find.text('Santo Terço'), findsWidgets);
    expect(find.text('Carregando…'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('TERÇO DE HOJE'), findsOneWidget);
    expect(find.text('Começar a rezar'), findsOneWidget);
    expect(find.textContaining('Mistérios'), findsWidgets);
  });

  testWidgets('falha essencial vira tela de erro fotografável',
      (tester) async {
    telaDeCelular(tester);
    await tester.pumpWidget(SantoTercoApp(
      inicializar: (avisos) async =>
          throw Exception('boom de teste na abertura'),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível abrir o Santo Terço'), findsOneWidget);
    expect(find.textContaining('boom de teste na abertura'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
  });

  testWidgets('aviso de recurso opcional aparece e deixa continuar',
      (tester) async {
    telaDeCelular(tester);
    await tester.pumpWidget(SantoTercoApp(
      inicializar: (avisos) async {
        await Repository.instance.load();
        await Settings.instance.load();
        avisos.add('Narração (TTS) não respondeu e foi ignorado.');
      },
    ));
    await tester.pumpAndSettle();
    expect(find.text('O app abriu com avisos'), findsOneWidget);
    expect(find.textContaining('Narração (TTS)'), findsOneWidget);
    await tester.tap(find.text('Continuar'));
    await tester.pumpAndSettle();
    expect(find.text('TERÇO DE HOJE'), findsOneWidget);
  });

  test('passo opcional travado estoura o timeout e vira aviso', () async {
    final avisos = <String>[];
    final nunca = Completer<void>();
    await passoOpcional(
      'Recurso travado',
      () => nunca.future,
      avisos,
      limite: const Duration(milliseconds: 50),
    );
    expect(avisos.single, contains('não respondeu'));
  });

  test('passo opcional que lança vira aviso, não exceção', () async {
    final avisos = <String>[];
    await passoOpcional(
      'Recurso quebrado',
      () async => throw Exception('falhou'),
      avisos,
    );
    expect(avisos.single, contains('não iniciou'));
    // v1.0.4: aviso curto na tela, sem stack trace (detalhe vai ao log).
    expect(avisos.single, isNot(contains('falhou')));
    expect(avisos.single.length, lessThan(80));
  });
}
