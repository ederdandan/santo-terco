import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/theme/theme.dart';
import 'package:santo_terco/ui/iniciar.dart';
import 'package:santo_terco/ui/screens/ajustes.dart';
import 'package:santo_terco/ui/screens/conclusao.dart';
import 'package:santo_terco/ui/screens/devocoes.dart';
import 'package:santo_terco/ui/screens/galeria.dart';
import 'package:santo_terco/ui/screens/historico.dart';
import 'package:santo_terco/ui/screens/home.dart';
import 'package:santo_terco/ui/screens/prayer.dart';
import 'package:santo_terco/ui/screens/rosario.dart';
import 'package:santo_terco/ui/widgets/common.dart';
import 'package:santo_terco/ui/widgets/visualizador.dart';

/// Auditoria visual v1.2.1: cada tela renderizada em 390×844, 360×740
/// e com a fonte do sistema ampliada (1.3×). Qualquer overflow do
/// framework (RenderFlex etc.) reprova o teste — é defeito visual.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
    await Settings.instance.load();
  });

  Widget app(Widget tela, {double escalaFonte = 1.0, int tema = 0}) {
    return CoresScope(
      cores: temas[tema],
      child: MaterialApp(
        theme: temaApp(tema, 1),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(escalaFonte)),
          child: child!,
        ),
        home: tela,
      ),
    );
  }

  Future<void> auditar(
    WidgetTester tester,
    String nome,
    Widget Function() tela, {
    bool rolar = true,
  }) async {
    for (final (largura, altura, escala) in [
      (390.0, 844.0, 1.0),
      (360.0, 740.0, 1.0),
      (360.0, 740.0, 1.3),
    ]) {
      tester.view.physicalSize = Size(largura, altura);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(tela(), escalaFonte: escala));
      await tester.pump(const Duration(milliseconds: 100));
      expect(
        tester.takeException(),
        isNull,
        reason: '$nome ${largura}x$altura fonte $escala',
      );
      if (rolar) {
        final rolavel = find.byType(Scrollable).first;
        if (rolavel.evaluate().isNotEmpty) {
          await tester.drag(rolavel, const Offset(0, -600));
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester.takeException(),
            isNull,
            reason: '$nome rolando ${largura}x$altura fonte $escala',
          );
          await tester.drag(rolavel, const Offset(0, -1200));
          await tester.pump(const Duration(milliseconds: 100));
          expect(
            tester.takeException(),
            isNull,
            reason: '$nome fim da rolagem ${largura}x$altura fonte $escala',
          );
        }
      }
    }
  }

  testWidgets('auditoria: tela inicial', (tester) async {
    await auditar(tester, 'home', () => const HomeScreen());
    // Cartões de devoção: subtítulo inteiro visível, sem corte.
    expect(find.text('63 passos · ± 15 min'), findsOneWidget);
  });

  testWidgets('auditoria: catálogo e detalhe de devoção', (tester) async {
    await auditar(tester, 'devocoes', () => const DevocoesScreen());
    await auditar(
      tester,
      'detalhe sao miguel',
      () => DevocaoDetalheScreen(devocao: devocaoPorId('sao_miguel')!),
    );
    await auditar(
      tester,
      'detalhe lagrimas',
      () => DevocaoDetalheScreen(devocao: devocaoPorId('lagrimas')!),
    );
  });

  testWidgets('auditoria: rosário completo', (tester) async {
    await auditar(tester, 'rosario', () => const RosarioScreen());
  });

  testWidgets('auditoria: ajustes e histórico', (tester) async {
    await auditar(tester, 'ajustes', () => const AjustesScreen());
    await auditar(tester, 'historico', () => const HistoricoScreen());
  });

  testWidgets('auditoria: galeria agrupada', (tester) async {
    await auditar(tester, 'galeria', () => const GaleriaScreen());
  });

  testWidgets('auditoria: folha de escolha do modo', (tester) async {
    await auditar(
      tester,
      'folha modo',
      () => const Scaffold(
        body: Align(
          alignment: Alignment.bottomCenter,
          child: FolhaModo(tipo: TipoTerco.mariano, grupo: 'gozosos'),
        ),
      ),
      rolar: false,
    );
  });

  testWidgets(
    'auditoria: oração (abertura, anúncio, Ave-Maria, guiado, bolso)',
    (tester) async {
      final c = TercoController.instance;
      await c.iniciar(
        tipo: TipoTerco.mariano,
        grupo: 'gozosos',
        modo: ModoOracao.volume,
      );
      await auditar(
        tester,
        'oracao abertura',
        () => const PrayerScreen(),
        rolar: false,
      );

      c.indice = 8; // anúncio do 1º mistério
      await auditar(
        tester,
        'oracao anuncio',
        () => const PrayerScreen(),
        rolar: false,
      );

      c.indice = 12; // Ave-Maria no meio da dezena
      await auditar(
        tester,
        'oracao ave-maria',
        () => const PrayerScreen(),
        rolar: false,
      );

      c.modo = ModoOracao.guiado;
      await auditar(
        tester,
        'oracao guiado',
        () => const PrayerScreen(),
        rolar: false,
      );

      c.modo = ModoOracao.volume;
      c.bolso = true;
      await auditar(
        tester,
        'oracao bolso',
        () => const PrayerScreen(),
        rolar: false,
      );
      c.bolso = false;
    },
  );

  testWidgets('auditoria: conclusão e visualizador', (tester) async {
    final c = TercoController.instance;
    await c.iniciar(
      tipo: TipoTerco.mariano,
      grupo: 'gozosos',
      modo: ModoOracao.volume,
    );
    await auditar(
      tester,
      'conclusao',
      () => const ConclusaoScreen(),
      rolar: false,
    );

    final itens = Repository.instance
        .imagensDe('gozosos_1')
        .take(3)
        .map(ItemVisualizador.doApp)
        .toList();
    await auditar(
      tester,
      'visualizador',
      () => VisualizadorImagens(
        itens: itens,
        rotuloTopo: 'Mistérios Gozosos · 1º mistério',
      ),
      rolar: false,
    );
  });

  testWidgets('auditoria: temas escuros na tela inicial', (tester) async {
    for (final tema in [1, 2]) {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(app(const HomeScreen(), tema: tema));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull, reason: 'home tema $tema');
    }
  });
}
