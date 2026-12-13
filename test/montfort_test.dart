import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/models.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';

Passo passo({
  String fase = 'dezena',
  String oracaoId = 'ave_maria',
  int conta = 4,
  String? misterioId = 'gozosos_1',
}) => Passo(
  fase: fase,
  dezena: 1,
  conta: conta,
  oracaoId: oracaoId,
  misterioId: misterioId,
  feedback: 'curto',
  totalContas: 10,
);

void main() {
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
    await Settings.instance.load();
  });

  group('pontos de Montfort', () {
    test('cada Ave-Maria tem o seu ponto, e eles trocam por conta', () {
      final repo = Repository.instance;
      final p4 = repo.meditacaoPara(passo(conta: 4), TipoTerco.mariano);
      final p5 = repo.meditacaoPara(passo(conta: 5), TipoTerco.mariano);
      expect(p4, isNotNull);
      expect(p4!.texto, contains('caridade do Pai Eterno'));
      expect(p4.rotulo, '4ª Ave-Maria');
      expect(p4.ia, isFalse);
      expect(p5!.texto, isNot(p4.texto));
    });

    test('Pai-Nosso da dezena, Credo e contas iniciais têm ponto', () {
      final repo = Repository.instance;
      final pn = repo.meditacaoPara(
        passo(oracaoId: 'pai_nosso', conta: 0),
        TipoTerco.rosario3,
      );
      expect(pn!.texto, contains('caridade de Deus'));
      final credo = repo.meditacaoPara(
        passo(fase: 'abertura', oracaoId: 'creio', conta: 0, misterioId: null),
        TipoTerco.mariano,
      );
      expect(credo!.texto, contains('Fé na presença de Deus'));
      final inicial = repo.meditacaoPara(
        passo(fase: 'contas_iniciais', conta: 1, misterioId: null),
        TipoTerco.mariano,
      );
      expect(inicial!.texto, contains('Pai Eterno'));
    });

    test('Luminosos vêm marcados como criados por IA', () {
      final med = Repository.instance.meditacaoPara(
        passo(misterioId: 'luminosos_1', conta: 1),
        TipoTerco.rosario4,
      );
      expect(med, isNotNull);
      expect(med!.ia, isTrue);
      expect(med.texto, contains('humildade de Jesus'));
    });

    test('fora do terço mariano não há ponto', () {
      expect(
        Repository.instance.meditacaoPara(passo(), TipoTerco.misericordia),
        isNull,
      );
      expect(
        Repository.instance.meditacaoPara(
          passo(oracaoId: 'gloria', conta: 0),
          TipoTerco.mariano,
        ),
        isNull,
      );
    });

    test('os 20 mistérios têm Pai-Nosso + 10 pontos', () {
      final misterios =
          Repository.instance.montfort['misterios'] as Map<String, dynamic>;
      expect(misterios.length, 20);
      for (final e in misterios.entries) {
        final m = e.value as Map<String, dynamic>;
        expect((m['aveMarias'] as List).length, 10, reason: e.key);
        expect(m['paiNosso'], isNotEmpty, reason: e.key);
      }
    });
  });

  group('interruptores', () {
    test('meditação e pinturas são independentes e persistem', () async {
      final s = Settings.instance;
      await s.update(() {
        s.meditacaoMontfort = false;
        s.mostrarPinturas = true;
      });
      expect(s.meditacaoMontfort, isFalse);
      expect(s.mostrarPinturas, isTrue);
      await s.update(() {
        s.meditacaoMontfort = true;
        s.mostrarPinturas = false;
        s.lerMeditacaoGuiado = true;
      });
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('meditacaoMontfort'), isTrue);
      expect(prefs.getBool('mostrarPinturas'), isFalse);
      expect(prefs.getBool('lerMeditacaoGuiado'), isTrue);
      // restaura padrões para os outros testes
      await s.update(() {
        s.meditacaoMontfort = true;
        s.mostrarPinturas = true;
        s.lerMeditacaoGuiado = false;
      });
    });
  });
}
