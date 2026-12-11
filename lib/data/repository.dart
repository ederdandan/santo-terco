import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'models.dart';

/// Carrega orações, mistérios e imagens dos JSONs em assets/data.
class Repository {
  static final Repository instance = Repository._();
  Repository._();

  Map<String, Oracao> oracoes = {};
  List<Misterio> misterios = [];
  Map<String, List<ImagemInfo>> imagensPorMisterio = {};
  ImagemInfo? imagemMisericordia;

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
    _loaded = true;
  }

  /// Todas as imagens que vêm com o app (galeria, seção "Imagens do app"):
  /// as 60 dos mistérios + Divina Misericórdia + devoções novas.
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
