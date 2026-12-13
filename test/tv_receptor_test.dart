import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/tv/tv_receptor.dart';

void main() {
  group('código de pareamento', () {
    test('aceita 6 dígitos, com ou sem espaço', () {
      expect(normalizarCodigo('483920'), '483920');
      expect(normalizarCodigo('483 920'), '483920');
      expect(normalizarCodigo(' 483 920 '), '483920');
    });

    test('rejeita código curto, longo ou vazio', () {
      expect(normalizarCodigo('12345'), isNull);
      expect(normalizarCodigo('1234567'), isNull);
      expect(normalizarCodigo(''), isNull);
      expect(normalizarCodigo('abcdef'), isNull);
    });
  });

  group('QR code da TV', () {
    test('extrai o código do formato do Santo Terço', () {
      expect(codigoDoQr('santo-terco-tv:483920'), '483920');
      expect(codigoDoQr('  santo-terco-tv:000001 '), '000001');
    });

    test('rejeita QR de outro app ou formato errado', () {
      expect(codigoDoQr('https://exemplo.com'), isNull);
      expect(codigoDoQr('483920'), isNull);
      expect(codigoDoQr('santo-terco-tv:12345'), isNull);
      expect(codigoDoQr('santo-terco-tv:483 920'), isNull);
      expect(codigoDoQr('outro-app:483920'), isNull);
    });
  });

  group('estado da apresentação', () {
    setUpAll(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      await Repository.instance.load();
    });

    test('monta estado com mistério, conta e pintura', () async {
      final c = TercoController.instance;
      await c.iniciar(
        tipo: TipoTerco.mariano,
        grupo: 'gozosos',
        modo: ModoOracao.volume,
      );
      // Avança até a 4ª Ave-Maria da 1ª dezena.
      while (!(c.passoAtual.conta == 4 && c.passoAtual.dezena == 1)) {
        await c.avancar();
        await Future<void>.delayed(const Duration(milliseconds: 260));
      }
      final estado = TvReceptor.instance.montarEstado(c);
      expect(estado['titulo'], contains('Anunciação'));
      expect(estado['conta'], 4);
      expect(estado['totalContas'], 10);
      expect(estado['contaNome'], contains('Ave Maria'));
      expect(estado['imagem'], isNotNull);
      expect(estado['imagem'], contains('images/misterios/'));
      expect(estado['proximaImagem'], isNotNull);
      expect(estado['proximaImagem'], isNot(estado['imagem']));
      expect(estado['obra'], isNotEmpty);
      await c.encerrarSemConcluir();
    });

    test('anúncio do mistério vira tela de transição', () async {
      final c = TercoController.instance;
      await c.iniciar(
        tipo: TipoTerco.mariano,
        grupo: 'dolorosos',
        modo: ModoOracao.toque,
      );
      while (c.passoAtual.oracaoId != 'pai_nosso' ||
          c.passoAtual.fase != 'dezena') {
        await c.avancar();
        await Future<void>.delayed(const Duration(milliseconds: 260));
      }
      final estado = TvReceptor.instance.montarEstado(c);
      expect(estado['anuncio'], isNotNull);
      expect((estado['anuncio'] as Map)['titulo'], isNotEmpty);
      await c.encerrarSemConcluir();
    });

    test('sem oração ativa, estado é de espera', () async {
      final c = TercoController.instance;
      await c.encerrarSemConcluir();
      final estado = TvReceptor.instance.montarEstado(c);
      expect(estado['aguardando'], isTrue);
    });
  });
}
