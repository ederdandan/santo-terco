import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/galeria.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
    await Settings.instance.load();
  });

  group('Rosário completo', () {
    test('3 terços = 191 passos, 15 mistérios, ordem Gozosos→Dolorosos→Gloriosos',
        () {
      final passos = gerarPassosRosario(3);
      expect(passos.length, 191);
      final grupos = <String>[];
      for (final p in passos) {
        if (p.grupo != null && (grupos.isEmpty || grupos.last != p.grupo)) {
          grupos.add(p.grupo!);
        }
      }
      expect(grupos, ['gozosos', 'dolorosos', 'gloriosos']);
      expect(passos.where((p) => p.oracaoId == 'ave_maria').length, 153);
      expect(passos.map((p) => p.secao).toSet().length, 16); // 0 + 1..15
    });

    test('4 terços = 251 passos, 20 mistérios, Luminosos no meio', () {
      final passos = gerarPassosRosario(4);
      expect(passos.length, 251);
      final grupos = <String>[];
      for (final p in passos) {
        if (p.grupo != null && (grupos.isEmpty || grupos.last != p.grupo)) {
          grupos.add(p.grupo!);
        }
      }
      expect(grupos, ['gozosos', 'luminosos', 'dolorosos', 'gloriosos']);
      expect(passos.where((p) => p.oracaoId == 'ave_maria').length, 203);
    });

    test('abertura e encerramento únicos', () {
      for (final tercos in [3, 4]) {
        final passos = gerarPassosRosario(tercos);
        expect(passos.where((p) => p.oracaoId == 'creio').length, 1);
        expect(passos.where((p) => p.oracaoId == 'oferecimento').length, 1);
        expect(passos.where((p) => p.oracaoId == 'salve_rainha').length, 1);
        expect(passos.where((p) => p.oracaoId == 'infinitas_gracas').length, 1);
        expect(passos.first.oracaoId, 'sinal_cruz');
        expect(passos.last.oracaoId, 'sinal_cruz');
      }
    });

    test('pausa natural entre terços: não avança sozinho, próximo avanço continua',
        () async {
      final c = TercoController.instance;
      await c.iniciar(
          tipo: TipoTerco.rosario3, grupo: 'gozosos', modo: ModoOracao.volume);
      // Último passo dos Gozosos: abertura 8 + 5 dezenas × 12 = índice 67.
      c.indice = 67;
      expect(c.passoAtual.grupo, 'gozosos');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await c.avancar();
      expect(c.aguardandoTransicao, isTrue);
      expect(c.proximoGrupoTransicao, 'dolorosos');
      expect(c.indice, 67); // não avançou: está pausado
      await Future<void>.delayed(const Duration(milliseconds: 300));
      await c.avancar();
      expect(c.aguardandoTransicao, isFalse);
      expect(c.indice, 68);
      expect(c.passoAtual.grupo, 'dolorosos');
      await c.encerrarSemConcluir();
    });

    test('histórico conta 3 ou 4 terços', () {
      expect(tercosDaDevocao(TipoTerco.rosario3), 3);
      expect(tercosDaDevocao(TipoTerco.rosario4), 4);
      expect(tercosDaDevocao(TipoTerco.mariano), 1);
      expect(nomeDevocao(TipoTerco.rosario3, ''), 'Rosário completo (3 terços)');
      expect(nomeDevocao(TipoTerco.rosario4, ''), 'Rosário completo (4 terços)');
    });
  });

  group('Devoções novas', () {
    test('São Miguel: 53 passos, 9 saudações × (invocação+PN+3AM) + 4 PN finais',
        () {
      final passos = gerarPassosSaoMiguel();
      expect(passos.length, 53);
      const coros = [
        'serafins', 'querubins', 'tronos', 'dominacoes', 'potestades',
        'virtudes', 'principados', 'arcanjos', 'anjos',
      ];
      for (final coro in coros) {
        expect(passos.where((p) => p.oracaoId == 'miguel_$coro').length, 1,
            reason: coro);
      }
      // 9 PN das saudações + 4 finais = 13 Pai-Nossos; 27 Ave-Marias.
      expect(passos.where((p) => p.oracaoId == 'pai_nosso').length, 13);
      expect(passos.where((p) => p.oracaoId == 'ave_maria').length, 27);
      final finais = passos
          .where((p) => (p.tituloExtra ?? '').startsWith('Pai-Nosso em honra'))
          .map((p) => p.tituloExtra)
          .toList();
      expect(finais, [
        'Pai-Nosso em honra de São Miguel Arcanjo',
        'Pai-Nosso em honra de São Gabriel Arcanjo',
        'Pai-Nosso em honra de São Rafael Arcanjo',
        'Pai-Nosso em honra de Anjo da Guarda',
      ]);
      expect(passos[1].oracaoId, 'deus_vinde');
      expect(passos[1].oracoesExtras, ['gloria']);
    });

    test('São José: 70 passos, 5 dezenas com a invocação certa', () {
      final passos = gerarPassosSaoJose();
      expect(passos.length, 70);
      expect(passos.where((p) => p.oracaoId == 'meu_glorioso_jose').length, 5);
      expect(passos.where((p) => p.oracaoId == 'jose_valei_me').length, 50);
      final misterios = passos
          .where((p) => p.oracaoId == 'meu_glorioso_jose')
          .map((p) => p.tituloExtra)
          .toList();
      expect(misterios.first, contains('Mt 1,19-21'));
      expect(misterios.last, contains('Mt 2,22-23'));
      expect(passos[passos.length - 2].oracaoId, 'oremos_jose');
    });

    test('Lágrimas: 63 passos, 7 grupos de 7', () {
      final passos = gerarPassosLagrimas();
      expect(passos.length, 63);
      expect(passos.where((p) => p.oracaoId == 'lagrimas_pequena').length, 49);
      // 7 contas grandes dos grupos + 3 finais.
      expect(passos.where((p) => p.oracaoId == 'lagrimas_grande').length, 10);
    });

    test('Espírito Santo: 67 passos, 7 dons × 7 invocações', () {
      final passos = gerarPassosEspiritoSanto();
      expect(passos.length, 67);
      expect(passos.where((p) => p.oracaoId == 'vinde_espirito').length, 49);
      for (final dom in [
        'sabedoria', 'entendimento', 'conselho', 'fortaleza',
        'ciencia', 'piedade', 'temor',
      ]) {
        expect(passos.where((p) => p.oracaoId == 'espirito_$dom').length, 1,
            reason: dom);
      }
    });

    test('Santa Teresinha: 29 passos, 24 Glórias com jaculatória', () {
      final passos = gerarPassosSantaTeresinha();
      expect(passos.length, 29);
      final glorias =
          passos.where((p) => p.oracaoId == 'gloria').toList();
      expect(glorias.length, 24);
      expect(glorias.every((p) => p.oracoesExtras.contains('teresinha_rogai')),
          isTrue);
    });

    test('todas as orações referenciadas existem nos dados', () {
      final repo = Repository.instance;
      for (final tipo in TipoTerco.values) {
        for (final p in gerarPassos(tipo, 'gozosos')) {
          if (p.oracaoId == 'livre') continue;
          expect(repo.oracoes.containsKey(p.oracaoId), isTrue,
              reason: '${tipo.name}: ${p.oracaoId}');
          for (final extra in p.oracoesExtras) {
            expect(repo.oracoes.containsKey(extra), isTrue,
                reason: '${tipo.name}: extra $extra');
          }
        }
      }
    });
  });

  group('Continuar, favoritos e modo lembrado', () {
    test('continuar de onde parou restaura o passo e descreve onde parou',
        () async {
      final c = TercoController.instance;
      await c.iniciar(
          tipo: TipoTerco.rosario4, grupo: 'gozosos', modo: ModoOracao.volume);
      c.indice = 100;
      await c.sairESalvar();
      final salvo = await TercoController.progressoSalvo();
      expect(salvo, isNotNull);
      expect(salvo!['indice'], 100);
      await c.iniciar(
        tipo: TipoTerco.values[salvo['tipo'] as int],
        grupo: salvo['grupo'] as String,
        modo: ModoOracao.values[salvo['modo'] as int],
        continuarDe: salvo['indice'] as int,
      );
      expect(c.indice, 100);
      final descricao = descricaoOndeParou(TipoTerco.rosario4, 'gozosos', 100);
      expect(descricao, contains('Rosário completo (4 terços)'));
      expect(descricao, contains('faltam'));
      await c.encerrarSemConcluir();
      expect(await TercoController.progressoSalvo(), isNull);
    });

    test('favoritar persiste e modo por devoção é lembrado', () async {
      final s = Settings.instance;
      expect(s.ehFavorita('sao_miguel'), isTrue); // padrão do esboço
      await s.alternarFavorita('lagrimas');
      expect(s.ehFavorita('lagrimas'), isTrue);
      await s.lembrarModo('sao_miguel', ModoOracao.guiado);
      expect(s.modoDaDevocao('sao_miguel'), ModoOracao.guiado);
      // Recarrega do SharedPreferences: persiste.
      final s2 = Settings.instance;
      await s2.load();
      expect(s2.ehFavorita('lagrimas'), isTrue);
      expect(s2.modoDaDevocao('sao_miguel'), ModoOracao.guiado);
      await s.alternarFavorita('lagrimas');
    });
  });

  group('Rotação de imagens', () {
    test('uma imagem por Ave-Maria com 10 imagens', () {
      for (var conta = 1; conta <= 10; conta++) {
        expect(posicaoImagem(conta, 10), conta - 1);
      }
      expect(posicaoImagem(0, 10), 0); // anúncio/Glória: imagem 1
    });

    test('com menos de 10 imagens, distribui sem quebrar', () {
      final posicoes = [
        for (var conta = 1; conta <= 10; conta++) posicaoImagem(conta, 3)
      ];
      expect(posicoes.first, 0);
      expect(posicoes.every((p) => p >= 0 && p < 3), isTrue);
      expect(posicoes.toSet(), {0, 1, 2});
    });
  });

  group('Galeria', () {
    test('imagem do app não pode ser deletada; a do usuário pode', () {
      expect(podeDeletarImagem(imagemDoApp: true), isFalse);
      expect(podeDeletarImagem(imagemDoApp: false), isTrue);
      // Mistérios (até 10 por mistério) + Misericórdia + devoções novas.
      final repo = Repository.instance;
      final esperado =
          repo.imagensPorMisterio.values.fold(0, (a, l) => a + l.length) + 1;
      expect(GaleriaStore.instance.imagensDoApp.length, esperado);
      expect(esperado, greaterThanOrEqualTo(67));
      for (final lista in repo.imagensPorMisterio.values) {
        expect(lista.length, lessThanOrEqualTo(10));
      }
    });

    test('adicionar copia o arquivo; deletar remove arquivo e registro',
        () async {
      final tmp = await Directory.systemTemp.createTemp('galeria_teste');
      addTearDown(() => tmp.delete(recursive: true));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'),
        (call) async => tmp.path,
      );
      final origem = File('${tmp.path}/foto.jpg')
        ..writeAsBytesSync([1, 2, 3, 4]);
      final store = GaleriaStore.instance;
      await store.load();
      final imagem = await store.adicionar(origem.path);
      expect(File(imagem.caminho).existsSync(), isTrue);
      expect(store.minhas.any((i) => i.id == imagem.id), isTrue);
      // Id de imagem do app / desconhecido: não deleta nada.
      expect(await store.deletar('goz_1'), isFalse);
      expect(await store.deletar(imagem.id), isTrue);
      expect(File(imagem.caminho).existsSync(), isFalse);
      expect(store.minhas.any((i) => i.id == imagem.id), isFalse);
    });
  });
}
