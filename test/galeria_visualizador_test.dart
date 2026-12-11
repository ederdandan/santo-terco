import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/ui/widgets/visualizador.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
    await Settings.instance.load();
  });

  group('Galeria agrupada (v1.2.0)', () {
    test('grupos por conjunto/mistério, Misericórdia e Devoções, sem perder imagem',
        () {
      final repo = Repository.instance;
      final grupos = agruparImagensDoApp(repo);

      final titulos = grupos.map((g) => g.titulo).toList();
      expect(titulos.first, 'Mistérios Gozosos');
      expect(titulos, contains('Mistérios Luminosos'));
      expect(titulos, contains('Mistérios Dolorosos'));
      expect(titulos, contains('Mistérios Gloriosos'));
      expect(titulos, contains('Divina Misericórdia'));
      expect(titulos, contains('Devoções'));

      // 20 subgrupos de mistério, cada um com o nome e até 10 imagens.
      final misterios = grupos.where((g) => g.titulo.startsWith('Mistérios'));
      expect(misterios.length, 20);
      for (final g in misterios) {
        expect(g.subtitulo, contains('mistério ·'));
        expect(g.imagens.length, inInclusiveRange(1, 10));
      }
      expect(grupos.first.subtitulo, '1º mistério · A Anunciação');

      // Nenhuma imagem do app fica de fora do agrupamento.
      final total = grupos.fold(0, (a, g) => a + g.imagens.length);
      expect(total, repo.imagensDoApp.length);
    });
  });

  group('Visualizador de imagens (v1.2.0)', () {
    List<ItemVisualizador> itensDeTeste() {
      final imagens = Repository.instance.imagensDe('gozosos_1');
      return imagens.take(3).map(ItemVisualizador.doApp).toList();
    }

    testWidgets('seta avança o contador; deslizar também', (tester) async {
      await tester.pumpWidget(MaterialApp(
        home: VisualizadorImagens(itens: itensDeTeste()),
      ));
      await tester.pump();
      expect(find.text('Imagem 1 de 3'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      expect(find.text('Imagem 2 de 3'), findsOneWidget);

      await tester.fling(find.byType(PageView), const Offset(-300, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Imagem 3 de 3'), findsOneWidget);
      // Na última não há seta para a frente.
      expect(find.byIcon(Icons.chevron_right), findsNothing);

      await tester.tap(find.byIcon(Icons.chevron_left));
      await tester.pumpAndSettle();
      expect(find.text('Imagem 2 de 3'), findsOneWidget);
      // Imagem do app: nenhum botão de deletar.
      expect(find.byIcon(Icons.delete_outline), findsNothing);
    });

    testWidgets('navegar na imagem durante a oração não muda a Ave-Maria',
        (tester) async {
      final c = TercoController.instance;
      await c.iniciar(
          tipo: TipoTerco.mariano,
          grupo: 'gozosos',
          modo: ModoOracao.volume);
      // Avança até a 2ª Ave-Maria da 1ª dezena.
      while (!(c.passoAtual.fase == 'dezena' &&
          c.passoAtual.oracaoId == 'ave_maria' &&
          c.passoAtual.conta == 2)) {
        c.avancar();
      }
      final indiceAntes = c.indice;
      final contaAntes = c.passoAtual.conta;

      final imagens = Repository.instance.imagensDe(c.passoAtual.misterioId!);
      await tester.pumpWidget(MaterialApp(
        home: VisualizadorImagens(
          itens: imagens.map(ItemVisualizador.doApp).toList(),
          indiceInicial: c.indiceImagemAtual(),
        ),
      ));
      await tester.pump();
      expect(find.text('Imagem 2 de ${imagens.length}'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.chevron_right));
      await tester.pumpAndSettle();
      await tester.fling(find.byType(PageView), const Offset(-300, 0), 800);
      await tester.pumpAndSettle();
      expect(find.text('Imagem 4 de ${imagens.length}'), findsOneWidget);

      // A oração continua exatamente onde estava.
      expect(c.indice, indiceAntes);
      expect(c.passoAtual.conta, contaAntes);
    });
  });
}
