import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models.dart';
import '../data/repository.dart';

enum ModoOracao { volume, toque, guiado }

String nomeModo(ModoOracao m) {
  switch (m) {
    case ModoOracao.volume:
      return 'Volume';
    case ModoOracao.toque:
      return 'Toque';
    case ModoOracao.guiado:
      return 'Guiado';
  }
}

enum TipoTerco { mariano, misericordia, livre }

String nomeDevocao(TipoTerco t, String grupo) {
  switch (t) {
    case TipoTerco.mariano:
      return 'Mistérios ${nomeGrupoPt(grupo)}';
    case TipoTerco.misericordia:
      return 'Divina Misericórdia';
    case TipoTerco.livre:
      return 'Terço Livre';
  }
}

String nomeGrupoPt(String grupo) {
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

/// Gera a lista linear de passos de cada devoção (spec: 71 / 63 passos).
List<Passo> gerarPassosMariano(String grupo) {
  final repo = Repository.instance;
  final misterios = repo.misteriosDoGrupo(grupo);
  final passos = <Passo>[];
  passos.add(const Passo(
      fase: 'abertura', dezena: 0, conta: 0, oracaoId: 'sinal_cruz', feedback: 'longo'));
  passos.add(const Passo(
      fase: 'abertura', dezena: 0, conta: 0, oracaoId: 'oferecimento', feedback: 'longo'));
  passos.add(const Passo(
      fase: 'abertura', dezena: 0, conta: 0, oracaoId: 'creio', feedback: 'longo'));
  passos.add(const Passo(
      fase: 'contas_iniciais', dezena: 0, conta: 0, oracaoId: 'pai_nosso', feedback: 'longo'));
  const intencoes = ['Fé', 'Esperança', 'Caridade'];
  for (var i = 0; i < 3; i++) {
    passos.add(Passo(
        fase: 'contas_iniciais',
        dezena: 0,
        conta: 0,
        oracaoId: 'ave_maria',
        feedback: 'curto',
        tituloExtra: 'Ave-Maria (${intencoes[i]})'));
  }
  passos.add(const Passo(
      fase: 'contas_iniciais', dezena: 0, conta: 0, oracaoId: 'gloria', feedback: 'longo'));
  for (var d = 0; d < 5; d++) {
    final mist = misterios.length > d ? misterios[d] : null;
    passos.add(Passo(
      fase: 'dezena',
      dezena: d + 1,
      conta: 0,
      oracaoId: 'pai_nosso',
      misterioId: mist?.id,
      feedback: 'sino',
      tituloExtra: 'Anúncio do mistério',
    ));
    for (var c = 1; c <= 10; c++) {
      passos.add(Passo(
        fase: 'dezena',
        dezena: d + 1,
        conta: c,
        oracaoId: 'ave_maria',
        misterioId: mist?.id,
        feedback: c == 5 ? 'curto_duplo' : 'curto',
      ));
    }
    passos.add(Passo(
      fase: 'dezena',
      dezena: d + 1,
      conta: 0,
      oracaoId: 'gloria',
      misterioId: mist?.id,
      feedback: 'longo',
      oracoesExtras: const ['o_meu_jesus'],
    ));
  }
  passos.add(const Passo(
      fase: 'encerramento', dezena: 0, conta: 0, oracaoId: 'infinitas_gracas', feedback: 'longo'));
  passos.add(const Passo(
      fase: 'encerramento', dezena: 0, conta: 0, oracaoId: 'salve_rainha', feedback: 'longo'));
  passos.add(const Passo(
      fase: 'encerramento', dezena: 0, conta: 0, oracaoId: 'sinal_cruz', feedback: 'longo'));
  return passos;
}

List<Passo> gerarPassosMisericordia() {
  final passos = <Passo>[];
  passos.add(const Passo(
      fase: 'abertura', dezena: 0, conta: 0, oracaoId: 'sinal_cruz', feedback: 'longo'));
  passos.add(const Passo(
      fase: 'abertura', dezena: 0, conta: 0, oracaoId: 'pai_nosso', feedback: 'longo'));
  passos.add(const Passo(
      fase: 'abertura', dezena: 0, conta: 0, oracaoId: 'ave_maria', feedback: 'curto'));
  passos.add(const Passo(
      fase: 'abertura', dezena: 0, conta: 0, oracaoId: 'creio', feedback: 'longo'));
  for (var d = 1; d <= 5; d++) {
    passos.add(Passo(
        fase: 'dezena', dezena: d, conta: 0, oracaoId: 'eterno_pai', feedback: 'longo'));
    for (var c = 1; c <= 10; c++) {
      passos.add(Passo(
          fase: 'dezena',
          dezena: d,
          conta: c,
          oracaoId: 'pela_dolorosa_paixao',
          feedback: c == 5 ? 'curto_duplo' : 'curto'));
    }
  }
  for (var i = 0; i < 3; i++) {
    passos.add(Passo(
        fase: 'encerramento',
        dezena: 0,
        conta: 0,
        oracaoId: 'deus_santo',
        feedback: 'longo',
        tituloExtra: 'Deus Santo (${i + 1}/3)'));
  }
  passos.add(const Passo(
      fase: 'encerramento', dezena: 0, conta: 0, oracaoId: 'sinal_cruz', feedback: 'longo'));
  return passos;
}

class HistoricoItem {
  final DateTime data;
  final String devocao;
  final int duracaoSegundos;
  HistoricoItem(
      {required this.data, required this.devocao, required this.duracaoSegundos});
  Map<String, dynamic> toJson() => {
        'data': data.toIso8601String(),
        'devocao': devocao,
        'duracaoSegundos': duracaoSegundos,
      };
  factory HistoricoItem.fromJson(Map<String, dynamic> j) => HistoricoItem(
        data: DateTime.parse(j['data'] as String),
        devocao: j['devocao'] as String,
        duracaoSegundos: (j['duracaoSegundos'] as num).toInt(),
      );
}

/// Configurações persistentes (SharedPreferences).
class Settings extends ChangeNotifier {
  static final Settings instance = Settings._();
  Settings._();

  ModoOracao modoPadrao = ModoOracao.volume;
  bool vibracao = true;
  bool sons = true;
  int ritmoSegundos = 18; // modo guiado, 8..40
  double velocidadeNaracao = 1.0;
  bool narracao = false;
  bool domingosPeloTempo = true;
  int tema = 0; // 0 Pergaminho, 1 Azul Mariano, 2 Noite
  int tamanhoTexto = 1; // 0 pequeno, 1 normal, 2 grande
  bool imagensPropriasSubstituem = false;
  int tercoLivreN = 50;
  List<String> diasRezados = []; // 'yyyy-MM-dd'
  List<HistoricoItem> historico = [];

  SharedPreferences? _prefs;

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    final p = _prefs!;
    modoPadrao = ModoOracao.values[p.getInt('modoPadrao') ?? 0];
    vibracao = p.getBool('vibracao') ?? true;
    sons = p.getBool('sons') ?? true;
    ritmoSegundos = p.getInt('ritmoSegundos') ?? 18;
    velocidadeNaracao = p.getDouble('velocidadeNaracao') ?? 1.0;
    narracao = p.getBool('narracao') ?? false;
    domingosPeloTempo = p.getBool('domingosPeloTempo') ?? true;
    tema = p.getInt('tema') ?? 0;
    tamanhoTexto = p.getInt('tamanhoTexto') ?? 1;
    imagensPropriasSubstituem = p.getBool('imagensPropriasSubstituem') ?? false;
    tercoLivreN = p.getInt('tercoLivreN') ?? 50;
    diasRezados = p.getStringList('diasRezados') ?? [];
    final hist = p.getString('historico');
    if (hist != null) {
      try {
        historico = (jsonDecode(hist) as List)
            .map((e) => HistoricoItem.fromJson(e as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    notifyListeners();
  }

  Future<void> _save() async {
    final p = _prefs;
    if (p == null) return;
    await p.setInt('modoPadrao', modoPadrao.index);
    await p.setBool('vibracao', vibracao);
    await p.setBool('sons', sons);
    await p.setInt('ritmoSegundos', ritmoSegundos);
    await p.setDouble('velocidadeNaracao', velocidadeNaracao);
    await p.setBool('narracao', narracao);
    await p.setBool('domingosPeloTempo', domingosPeloTempo);
    await p.setInt('tema', tema);
    await p.setInt('tamanhoTexto', tamanhoTexto);
    await p.setBool('imagensPropriasSubstituem', imagensPropriasSubstituem);
    await p.setInt('tercoLivreN', tercoLivreN);
    await p.setStringList('diasRezados', diasRezados);
    await p.setString(
        'historico', jsonEncode(historico.map((e) => e.toJson()).toList()));
  }

  Future<void> update(void Function() fn) async {
    fn();
    notifyListeners();
    await _save();
  }

  int get sequenciaDias {
    if (diasRezados.isEmpty) return 0;
    final dias = diasRezados
        .map((s) => DateTime.parse(s))
        .map((d) => DateTime(d.year, d.month, d.day))
        .toSet()
        .toList()
      ..sort();
    var seq = 1;
    for (var i = dias.length - 1; i > 0; i--) {
      if (dias[i].difference(dias[i - 1]).inDays == 1) {
        seq++;
      } else {
        break;
      }
    }
    // Só conta se o último dia for hoje ou ontem.
    final hoje = DateTime.now();
    final hojeD = DateTime(hoje.year, hoje.month, hoje.day);
    if (dias.last != hojeD &&
        dias.last != hojeD.subtract(const Duration(days: 1))) {
      return 0;
    }
    return seq;
  }

  bool rezouNoDia(DateTime dia) {
    final chave = _chaveDia(dia);
    return diasRezados.contains(chave);
  }

  static String _chaveDia(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> registrarConclusao(
      {required DateTime inicio, required String devocao}) async {
    final duracao = DateTime.now().difference(inicio).inSeconds;
    historico.add(HistoricoItem(
        data: inicio, devocao: devocao, duracaoSegundos: duracao));
    final chave = _chaveDia(inicio);
    if (!diasRezados.contains(chave)) diasRezados.add(chave);
    notifyListeners();
    await _save();
  }

  /// Embaralha as imagens 2 e 3 de cada mistério (a 1ª é fixa).
  /// Retorna a ordem de índices por mistério para este terço.
  Map<String, List<int>> sortearOrdemImagens() {
    final rnd = Random();
    final ordem = <String, List<int>>{};
    for (final entry in Repository.instance.imagensPorMisterio.entries) {
      final n = entry.value.length;
      if (n <= 1) {
        ordem[entry.key] = List.generate(n, (i) => i);
      } else {
        final resto = List.generate(n - 1, (i) => i + 1)..shuffle(rnd);
        ordem[entry.key] = [0, ...resto];
      }
    }
    return ordem;
  }
}

/// Controlador da sessão de oração em curso.
class TercoController extends ChangeNotifier {
  static final TercoController instance = TercoController._();
  TercoController._();

  TipoTerco tipo = TipoTerco.mariano;
  String grupo = 'luminosos';
  ModoOracao modo = ModoOracao.volume;
  List<Passo> passos = [];
  int indice = 0;
  DateTime inicio = DateTime.now();
  bool ativo = false;
  bool bolso = false;
  bool pausado = false; // modo guiado
  Timer? _timerGuiado;
  DateTime? _inicioPasso;
  int tercoLivreTotal = 50;
  Map<String, List<int>> ordemImagens = {};
  void Function(Passo passo)? onPasso; // feedback (vibração/som/TTS)
  void Function()? onConcluir;
  DateTime _ultimoAvanco = DateTime.fromMillisecondsSinceEpoch(0);

  Passo get passoAtual => passos[indice];
  int get totalPassos => passos.length;
  bool get noPrimeiro => indice == 0;
  bool get noUltimo => indice == passos.length - 1;

  /// Imagem atual do mistério (regra MVP com 3 imagens:
  /// Ave-Marias 1-4 → imagem 1; 5-7 → imagem 2; 8-10 → imagem 3.
  /// Fora das Ave-Marias, imagem 1.)
  ImagemInfo? imagemAtual() {
    final p = passoAtual;
    if (p.misterioId == null) return null;
    final mid = p.misterioId!;
    final lista = Repository.instance.imagensDe(mid);
    if (lista.isEmpty) return null;
    final ordem = ordemImagens[mid] ??
        ordemImagens[_chaveCurta(mid)] ??
        List.generate(lista.length, (i) => i);
    int pos;
    if (p.conta >= 1 && p.conta <= 4) {
      pos = 0;
    } else if (p.conta >= 5 && p.conta <= 7) {
      pos = 1;
    } else if (p.conta >= 8) {
      pos = 2;
    } else {
      pos = 0;
    }
    if (pos >= ordem.length) pos = ordem.length - 1;
    final idx = ordem[pos];
    return lista[idx];
  }

  int indiceImagemAtual() {
    final p = passoAtual;
    if (p.conta >= 1 && p.conta <= 4) return 0;
    if (p.conta >= 5 && p.conta <= 7) return 1;
    if (p.conta >= 8) return 2;
    return 0;
  }

  String _chaveCurta(String id) {
    const curto = {
      'gozosos': 'goz',
      'dolorosos': 'dol',
      'gloriosos': 'glo',
      'luminosos': 'lum',
    };
    final m = Repository.instance.misterioPorId(id);
    if (m == null) return id;
    return '${curto[m.grupo]}_${m.numero}';
  }

  Future<void> iniciar(
      {required TipoTerco tipo,
      required String grupo,
      required ModoOracao modo,
      int? continuarDe,
      int? livreTotal}) async {
    this.tipo = tipo;
    this.grupo = grupo;
    this.modo = modo;
    tercoLivreTotal = livreTotal ?? Settings.instance.tercoLivreN;
    if (tipo == TipoTerco.mariano) {
      passos = gerarPassosMariano(grupo);
    } else if (tipo == TipoTerco.misericordia) {
      passos = gerarPassosMisericordia();
    } else {
      passos = List.generate(
          tercoLivreTotal,
          (i) => Passo(
              fase: 'dezena',
              dezena: (i ~/ 10) + 1,
              conta: (i % 10) + 1,
              oracaoId: 'livre',
              feedback: (i % 10 == 9) ? 'longo' : 'curto',
              tituloExtra: 'Conta ${i + 1}'));
    }
    ordemImagens = Settings.instance.sortearOrdemImagens();
    indice = continuarDe ?? 0;
    inicio = DateTime.now();
    ativo = true;
    bolso = false;
    pausado = false;
    _inicioPasso = DateTime.now();
    await _salvarProgresso();
    _dispararFeedback();
    if (modo == ModoOracao.guiado) _agendarGuiado();
    notifyListeners();
  }

  bool _debounce() {
    final agora = DateTime.now();
    if (agora.difference(_ultimoAvanco).inMilliseconds < 250) return false;
    _ultimoAvanco = agora;
    return true;
  }

  Future<void> avancar() async {
    if (!ativo || !_debounce()) return;
    if (noUltimo) {
      await concluir();
      return;
    }
    indice++;
    _inicioPasso = DateTime.now();
    await _salvarProgresso();
    _dispararFeedback();
    if (modo == ModoOracao.guiado) _agendarGuiado();
    notifyListeners();
  }

  Future<void> voltar() async {
    if (!ativo || !_debounce()) return;
    if (noPrimeiro) return;
    indice--;
    _inicioPasso = DateTime.now();
    await _salvarProgresso();
    _dispararFeedback();
    if (modo == ModoOracao.guiado) _agendarGuiado();
    notifyListeners();
  }

  void _dispararFeedback() {
    if (passos.isEmpty) return;
    onPasso?.call(passoAtual);
  }

  void _agendarGuiado() {
    _timerGuiado?.cancel();
    if (pausado) return;
    final segundos = Settings.instance.ritmoSegundos;
    _timerGuiado = Timer(Duration(seconds: segundos), () {
      if (ativo && !pausado) avancar();
    });
  }

  void pausarGuiado() {
    pausado = true;
    _timerGuiado?.cancel();
    notifyListeners();
  }

  void retomarGuiado() {
    pausado = false;
    _agendarGuiado();
    notifyListeners();
  }

  Duration get tempoRestantePasso {
    if (modo != ModoOracao.guiado || _inicioPasso == null) {
      return Duration(seconds: Settings.instance.ritmoSegundos);
    }
    final decorrido = DateTime.now().difference(_inicioPasso!);
    final total = Duration(seconds: Settings.instance.ritmoSegundos);
    final resto = total - decorrido;
    return resto.isNegative ? Duration.zero : resto;
  }

  Future<void> concluir() async {
    _timerGuiado?.cancel();
    ativo = false;
    final devocao = nomeDevocao(tipo, grupo);
    await Settings.instance
        .registrarConclusao(inicio: inicio, devocao: devocao);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('progresso');
    onConcluir?.call();
    notifyListeners();
  }

  Future<void> sairESalvar() async {
    _timerGuiado?.cancel();
    ativo = false;
    await _salvarProgresso();
    notifyListeners();
  }

  Future<void> _salvarProgresso() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        'progresso',
        jsonEncode({
          'tipo': tipo.index,
          'grupo': grupo,
          'modo': modo.index,
          'indice': indice,
          'total': passos.length,
          'inicio': inicio.toIso8601String(),
          'livreTotal': tercoLivreTotal,
        }));
  }

  /// Progresso salvo há menos de 24 h, se houver.
  static Future<Map<String, dynamic>?> progressoSalvo() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('progresso');
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final inicio = DateTime.parse(m['inicio'] as String);
      if (DateTime.now().difference(inicio).inHours >= 24) return null;
      return m;
    } catch (_) {
      return null;
    }
  }
}
