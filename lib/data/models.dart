// Modelos de dados do Santo Terço.
class Oracao {
  final String id;
  final String titulo;
  final String texto;
  Oracao({required this.id, required this.titulo, required this.texto});
  factory Oracao.fromJson(Map<String, dynamic> j) => Oracao(
        id: j['id'] as String,
        titulo: j['titulo'] as String,
        texto: j['texto'] as String,
      );
}

class Misterio {
  final String id;
  final String grupo; // gozosos | dolorosos | gloriosos | luminosos
  final int numero;
  final String titulo;
  final String referencia;
  final String meditacao;
  final String fruto;
  final List<String> frases;
  Misterio({
    required this.id,
    required this.grupo,
    required this.numero,
    required this.titulo,
    required this.referencia,
    required this.meditacao,
    required this.fruto,
    required this.frases,
  });
  factory Misterio.fromJson(Map<String, dynamic> j) => Misterio(
        id: j['id'] as String,
        grupo: j['grupo'] as String,
        numero: (j['numero'] as num).toInt(),
        titulo: j['titulo'] as String,
        referencia: j['referencia'] as String,
        meditacao: j['meditacao'] as String,
        fruto: j['fruto'] as String,
        frases: (j['frases'] as List).map((e) => e.toString()).toList(),
      );
  String get nomeGrupo {
    switch (grupo) {
      case 'gozosos':
        return 'Gozosos';
      case 'dolorosos':
        return 'Dolorosos';
      case 'gloriosos':
        return 'Gloriosos';
      case 'luminosos':
        return 'Luminosos';
      default:
        return grupo;
    }
  }
}

class ImagemInfo {
  final String misterioId;
  final String arquivo; // caminho relativo em assets, ex: images/misterios/gozosos_1/01.webp
  final String obra;
  final String artista;
  final int? ano;
  final double focalX;
  final double focalY;
  final String licenca;
  final String? fonteUrl;
  final bool placeholder;
  ImagemInfo({
    required this.misterioId,
    required this.arquivo,
    required this.obra,
    required this.artista,
    this.ano,
    this.focalX = 0.5,
    this.focalY = 0.5,
    required this.licenca,
    this.fonteUrl,
    this.placeholder = false,
  });
  factory ImagemInfo.fromJson(Map<String, dynamic> j) {
    final pf = j['pontoFocal'] as Map<String, dynamic>?;
    return ImagemInfo(
      misterioId: j['misterioId'] as String,
      arquivo: j['arquivo'] as String,
      obra: (j['obra'] ?? '') as String,
      artista: (j['artista'] ?? '') as String,
      ano: j['ano'] == null ? null : (j['ano'] as num).toInt(),
      focalX: pf == null ? 0.5 : (pf['x'] as num?)?.toDouble() ?? 0.5,
      focalY: pf == null ? 0.5 : (pf['y'] as num?)?.toDouble() ?? 0.5,
      licenca: (j['licenca'] ?? '') as String,
      fonteUrl: j['fonteUrl'] as String?,
      placeholder: (j['placeholder'] ?? false) as bool,
    );
  }
}

/// Um passo da máquina de estados do terço.
class Passo {
  final String fase; // abertura | contas_iniciais | dezena | encerramento
  final int dezena; // 0 fora das dezenas, 1..5 nas dezenas
  final int conta; // 0 fora das contas repetidas, 1..N nelas
  final String oracaoId;
  final String? misterioId; // mistério mariano ou chave de imagem da devoção
  final String feedback; // curto | longo | sino | longo_duplo | conclusao
  final String? tituloExtra; // ex: "Ave-Maria (Fé)"
  final List<String> oracoesExtras; // orações ditas junto neste passo
  final int secao; // seção atual (mistério/coro/dor/dom), 0 fora delas
  final int totalSecoes; // total de seções da devoção (barrinhas)
  final int totalContas; // contas repetidas por seção (10, 7, 3, 24...)
  final String? grupo; // conjunto mariano do passo (Rosário completo)
  const Passo({
    required this.fase,
    required this.dezena,
    required this.conta,
    required this.oracaoId,
    this.misterioId,
    required this.feedback,
    this.tituloExtra,
    this.oracoesExtras = const [],
    this.secao = 0,
    this.totalSecoes = 0,
    this.totalContas = 10,
    this.grupo,
  });
}
