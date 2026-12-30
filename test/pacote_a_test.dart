import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/galeria.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/liturgia.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/theme/theme.dart';
import 'package:santo_terco/ui/screens/prayer.dart';
import 'package:santo_terco/ui/widgets/common.dart';

/// Pacote A da auditoria: troca de modo no meio da oração, Voltar do
/// Android, promessas da UI (Montfort no anúncio, pintura no guiado,
/// minhas imagens, Lágrimas) e persistência defensiva.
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
    GaleriaStore.instance.minhas = [];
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

  test('trocar de modo: entrar no guiado agenda, sair cancela', () async {
    final c = TercoController.instance;
    Settings.instance.ritmoSegundos = 1;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    final inicio = c.indice;
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(c.indice, inicio, reason: 'volume não avança sozinho');

    c.trocarModo(ModoOracao.guiado);
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    expect(c.indice, greaterThan(inicio),
        reason: 'entrar no guiado agenda o timer');

    c.trocarModo(ModoOracao.toque);
    final parado = c.indice;
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    expect(c.indice, parado,
        reason: 'sair do guiado cancela o timer');
    await c.sairESalvar();
  });

  testWidgets('Voltar do Android abre o diálogo de sair, sem pop direto',
      (tester) async {
    telaDeCelular(tester);
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    await tester.pumpWidget(
      CoresScope(
        cores: temas[0],
        child: MaterialApp(
          theme: temaApp(0, 1),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.push(
                  ctx,
                  MaterialPageRoute(builder: (_) => const PrayerScreen()),
                ),
                child: const Text('abrir oração'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir oração'));
    await tester.pumpAndSettle();
    expect(find.text('MISTÉRIOS GOZOSOS'), findsOneWidget);

    // Voltar: diálogo, continua na oração.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Sair da oração?'), findsOneWidget);
    await tester.tap(find.text('Continuar rezando'));
    await tester.pumpAndSettle();
    expect(find.text('MISTÉRIOS GOZOSOS'), findsOneWidget);
    expect(c.ativo, isTrue);

    // Voltar de novo e sair guardando: sai de verdade e desativa.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair e guardar'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Sair da oração?'), findsNothing);
    expect(c.ativo, isFalse);
    expect(find.text('abrir oração'), findsOneWidget);
  });

  testWidgets('anúncio mostra o cartão de Montfort do Pai-Nosso',
      (tester) async {
    telaDeCelular(tester);
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    c.indice = c.passos.indexWhere(
      (p) => p.fase == 'dezena' && p.oracaoId == 'pai_nosso',
    );
    await tester.pumpWidget(app(const PrayerScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('MEDITAÇÃO DE MONTFORT · PAI-NOSSO'),
        findsOneWidget);
    expect(find.textContaining('Fruto:', findRichText: true), findsOneWidget);
    await c.sairESalvar();
  });

  testWidgets('guiado mostra pintura e anúncio tem meditação e fruto',
      (tester) async {
    telaDeCelular(tester);
    final c = TercoController.instance;
    Settings.instance.ritmoSegundos = 40;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.guiado,
    );
    c.indice = c.passos.indexWhere(
      (p) => p.fase == 'dezena' && p.oracaoId == 'pai_nosso',
    );
    await tester.pumpWidget(app(const PrayerScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(ImagemMisterio), findsOneWidget);
    expect(find.textContaining('Fruto:', findRichText: true), findsOneWidget);
    c.trocarModo(ModoOracao.volume);
    await c.sairESalvar();
  });

  testWidgets('minha imagem entra na conta 5 da dezena mariana',
      (tester) async {
    telaDeCelular(tester);
    Settings.instance.incluirMinhasImagens = true;
    GaleriaStore.instance.minhas = [
      ImagemUsuario(
        id: '1',
        caminho: '/tmp/minha-imagem-de-teste.jpg',
        titulo: 'Minha',
        adicionadaEm: DateTime(2026, 12, 29),
      ),
    ];
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    c.indice = c.passos.indexWhere(
      (p) => p.fase == 'dezena' && p.conta == 5,
    );
    await tester.pumpWidget(app(const PrayerScreen()));
    await tester.pump(const Duration(milliseconds: 200));
    // Imagem do usuário (Image.file) no lugar da pintura do mistério.
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(ImagemMisterio), findsNothing);
    Settings.instance.incluirMinhasImagens = false;
    GaleriaStore.instance.minhas = [];
    await c.sairESalvar();
  });

  test('Lágrimas: cada dor tem pintura do acervo', () {
    final passos = gerarPassos(TipoTerco.lagrimas, 'dolorosos');
    final comImagem = passos.where((p) => p.misterioId != null);
    expect(comImagem, isNotEmpty);
    for (final p in comImagem) {
      expect(
        Repository.instance.imagensDe(p.misterioId!),
        isNotEmpty,
        reason: 'passo ${p.oracaoId} dor ${p.secao} sem pintura',
      );
      // Chave curta de imagem, não mistério mariano: a tela continua
      // sendo a da devoção (não cai na tela de Ave-Maria).
      expect(Repository.instance.misterioPorId(p.misterioId!), isNull);
    }
  });

  test('Settings.load com dados corrompidos não estoura nem apaga',
      () async {
    SharedPreferences.setMockInitialValues({
      'modoPadrao': 99,
      'tema': 'azul',
      'ritmoSegundos': 999,
      'historico': 'lixo{{{',
      'diasRezados': ['2026-12-28', 'invalido'],
    });
    await Settings.instance.load();
    expect(Settings.instance.tema, 0);
    expect(Settings.instance.ritmoSegundos, 40);
    expect(Settings.instance.historico, isEmpty);

    // Mexer num ajuste não grava histórico/dias vazios por cima.
    await Settings.instance.update(() => Settings.instance.vibracao = false);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('historico'), 'lixo{{{');
    expect(prefs.getStringList('diasRezados'), ['2026-12-28', 'invalido']);
  });

  test('progressoSalvo valida tipo/modo/grupo/índice', () async {
    Map<String, dynamic> progresso(Map<String, dynamic> extra) => {
      'tipo': TipoTerco.mariano.index,
      'grupo': 'gozosos',
      'modo': ModoOracao.volume.index,
      'indice': 3,
      'inicio': DateTime.now().toIso8601String(),
      'livreTotal': 50,
      ...extra,
    };

    SharedPreferences.setMockInitialValues({
      'progresso': jsonEncode(progresso({})),
    });
    expect(await TercoController.progressoSalvo(), isNotNull);

    for (final invalido in [
      {'indice': 9999},
      {'indice': -1},
      {'tipo': 99},
      {'modo': 99},
      {'grupo': 'inventado'},
    ]) {
      SharedPreferences.setMockInitialValues({
        'progresso': jsonEncode(progresso(invalido)),
      });
      expect(
        await TercoController.progressoSalvo(),
        isNull,
        reason: 'progresso inválido $invalido deveria ser ignorado',
      );
    }
  });

  test('nome do tempo litúrgico para o selo', () {
    expect(nomeTempoCompleto(TempoLiturgico.comum), 'Tempo Comum');
    expect(nomeTempoCompleto(TempoLiturgico.advento), 'Tempo do Advento');
    expect(nomeTempoCompleto(TempoLiturgico.quaresma), 'Tempo da Quaresma');
    expect(nomeTempoCompleto(TempoLiturgico.natal), 'Tempo do Natal');
  });
}
