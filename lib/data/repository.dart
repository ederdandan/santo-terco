import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'models.dart';
import '../engine/terco.dart' show TipoTerco;

/// Carrega orações, mistérios e imagens dos JSONs em assets/data.
class Repository {
  static final Repository instance = Repository._();
  Repository._();

  Map<String, Oracao> oracoes = {};
  List<Misterio> misterios = [];
  Map<String, List<ImagemInfo>> imagensPorMisterio = {};
  ImagemInfo? imagemMisericordia;
  Map<String, dynamic> montfort = {};

  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    final oracoesJson =
        jsonDecode(await rootBundle.loadString('assets/data/oracoes.json'))
            as List;
    oracoes = {
      for (final e in oracoesJson)
        (e['id'] as String): Oracao.fromJson(e as Map<String, dynamic>)
    };
    final misteriosJson =
        jsonDecode(await rootBundle.loadString('assets/data/misterios.json'))
            as List;
    misterios = misteriosJson
        .map((e) => Misterio.fromJson(e as Map<String, dynamic>))
        .toList();
    try {
      final imagensJson =
          jsonDecode(await rootBundle.loadString('assets/data/imagens.json'))
              as List;
      for (final e in imagensJson) {
        final img = ImagemInfo.fromJson(e as Map<String, dynamic>);
        if (img.misterioId == 'misericordia') {
          imagemMisericordia = img;
        } else {
          imagensPorMisterio.putIfAbsent(img.misterioId, () => []).add(img);
        }
      }
    } catch (_) {
      // Sem imagens.json, as telas usam o medalhão desenhado.
    }
    try {
      montfort = jsonDecode(
        await rootBundle.loadString('assets/data/montfort.json'),
      ) as Map<String, dynamic>;
    } catch (_) {
      montfort = {};
    }
    _loaded = true;
  }

  /// Todas as imagens que vêm com o app (galeria, seção "Imagens do app"):
  /// 207 no total — 200 dos mistérios (10 por mistério) + Divina
  /// Misericórdia + São Miguel (3) + Santa Teresinha (3).
  /// Estas imagens NUNCA podem ser deletadas pelo usuário.
  List<ImagemInfo> get imagensDoApp {
    final todas = <ImagemInfo>[];
    for (final lista in imagensPorMisterio.values) {
      todas.addAll(lista);
    }
    if (imagemMisericordia != null) todas.add(imagemMisericordia!);
    return todas;
  }

  List<Misterio> misteriosDoGrupo(String grupo) =>
      misterios.where((m) => m.grupo == grupo).toList()
        ..sort((a, b) => a.numero.compareTo(b.numero));

  Misterio? misterioPorId(String id) {
    for (final m in misterios) {
      if (m.id == id) return m;
    }
    return null;
  }

  /// Imagens de um mistério. Normaliza ids curtos (goz_1) e longos (gozosos_1).
  List<ImagemInfo> imagensDe(String misterioId) {
    if (imagensPorMisterio.containsKey(misterioId)) {
      return imagensPorMisterio[misterioId]!;
    }
    const curto = {
      'gozosos': 'goz',
      'dolorosos': 'dol',
      'gloriosos': 'glo',
      'luminosos': 'lum',
    };
    for (final m in misterios) {
      if (m.id == misterioId) {
        final chave = '${curto[m.grupo]}_${m.numero}';
        if (imagensPorMisterio.containsKey(chave)) {
          return imagensPorMisterio[chave]!;
        }
      }
    }
    return const [];
  }
}

/// Um grupo da galeria: cabeçalho + imagens (v1.2.0, galeria agrupada —
/// antes era uma grade única com as 207 pinturas misturadas).
class GrupoGaleria {
  final String titulo; // ex.: "Mistérios Gozosos"
  final String? subtitulo; // ex.: "1º mistério · A Anunciação"
  final List<ImagemInfo> imagens;
  const GrupoGaleria({
    required this.titulo,
    this.subtitulo,
    required this.imagens,
  });
}

const _nomesDevocaoGaleria = {
  'sao_miguel': 'São Miguel Arcanjo',
  'santa_teresinha': 'Santa Teresinha',
  'sao_jose': 'São José',
  'lagrimas': 'Lágrimas de Nossa Senhora',
  'espirito_santo': 'Espírito Santo',
};

/// Agrupa as imagens do app para a galeria: os quatro conjuntos de
/// mistérios (subgrupo por mistério, com nome), Divina Misericórdia e
/// Devoções. Nenhuma imagem fica de fora: chaves desconhecidas caem em
/// "Devoções" com o próprio nome.
List<GrupoGaleria> agruparImagensDoApp(Repository repo) {
  final grupos = <GrupoGaleria>[];
  const ordemGrupos = ['gozosos', 'luminosos', 'dolorosos', 'gloriosos'];
  const nomesGrupos = {
    'gozosos': 'Mistérios Gozosos',
    'luminosos': 'Mistérios Luminosos',
    'dolorosos': 'Mistérios Dolorosos',
    'gloriosos': 'Mistérios Gloriosos',
  };
  final chavesUsadas = <String>{};
  for (final grupo in ordemGrupos) {
    for (final m in repo.misteriosDoGrupo(grupo)) {
      final imagens = repo.imagensDe(m.id);
      if (imagens.isEmpty) continue;
      // Marca a chave curta (goz_1) como usada para não repetir depois.
      for (final img in imagens) {
        chavesUsadas.add(img.misterioId);
      }
      grupos.add(GrupoGaleria(
        titulo: nomesGrupos[grupo]!,
        subtitulo: '${m.numero}º mistério · ${m.titulo}',
        imagens: imagens,
      ));
    }
  }
  if (repo.imagemMisericordia != null) {
    grupos.add(GrupoGaleria(
      titulo: 'Divina Misericórdia',
      imagens: [repo.imagemMisericordia!],
    ));
  }
  final devocoes = repo.imagensPorMisterio.entries
      .where((e) => !chavesUsadas.contains(e.key))
      .toList()
    ..sort((a, b) => a.key.compareTo(b.key));
  for (final e in devocoes) {
    grupos.add(GrupoGaleria(
      titulo: 'Devoções',
      subtitulo: _nomesDevocaoGaleria[e.key] ?? e.key,
      imagens: e.value,
    ));
  }
  return grupos;
}


/// Ponto de meditação de Montfort para uma conta (v1.5.0).
class Meditacao {
  final String texto;
  final String rotulo; // ex.: "4ª Ave-Maria", "Pai-Nosso", "Credo"
  final bool ia; // Luminosos: criado por IA, não é texto de Montfort
  const Meditacao(this.texto, this.rotulo, {this.ia = false});
}

extension MontfortRepo on Repository {
  /// Um ponto para cada conta do terço mariano e do Rosário completo:
  /// Credo, Pai-Nosso e 3 Ave-Marias iniciais, e em cada dezena o
  /// Pai-Nosso + as 10 Ave-Marias. Fora disso, null.
  Meditacao? meditacaoPara(Passo passo, TipoTerco tipo) {
    if (tipo != TipoTerco.mariano &&
        tipo != TipoTerco.rosario3 &&
        tipo != TipoTerco.rosario4) {
      return null;
    }
    final abertura = montfort['abertura'] as Map<String, dynamic>?;
    if (passo.oracaoId == 'creio' && abertura != null) {
      final pontos = (abertura['credo'] as List).cast<String>();
      return Meditacao(
        pontos.asMap().entries.map((e) => '${e.key + 1}º ${e.value}').join('\n'),
        'Credo',
      );
    }
    if (passo.fase == 'contas_iniciais' && abertura != null) {
      if (passo.oracaoId == 'pai_nosso') {
        return Meditacao(abertura['paiNosso'] as String, 'Pai-Nosso');
      }
      if (passo.oracaoId == 'ave_maria' && passo.conta >= 1 && passo.conta <= 3) {
        final lista = (abertura['aveMarias'] as List).cast<String>();
        return Meditacao(lista[passo.conta - 1], '${passo.conta}ª Ave-Maria');
      }
      return null;
    }
    if (passo.fase == 'dezena' && passo.misterioId != null) {
      final misterios = montfort['misterios'] as Map<String, dynamic>?;
      final m = misterios?[passo.misterioId] as Map<String, dynamic>?;
      if (m == null) return null;
      final ia = m['ia'] == true;
      if (passo.oracaoId == 'pai_nosso') {
        return Meditacao(m['paiNosso'] as String, 'Pai-Nosso', ia: ia);
      }
      if (passo.oracaoId == 'ave_maria' && passo.conta >= 1 && passo.conta <= 10) {
        final lista = (m['aveMarias'] as List).cast<String>();
        return Meditacao(lista[passo.conta - 1], '${passo.conta}ª Ave-Maria', ia: ia);
      }
    }
    return null;
  }
}
