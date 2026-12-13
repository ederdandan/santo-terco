import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../data/repository.dart';
import '../engine/terco.dart';

/// Receptor de TV (v1.4.0): a página no GitHub Pages
/// (https://ederdandan.github.io/santo-terco/) mostra um código de 6
/// dígitos e um QR code; o app pareia pelo código e passa a enviar o
/// estado da apresentação a cada passo. A TV desenha por conta própria,
/// então a tela do celular pode apagar e o volume com tela apagada
/// avança conta e foto na TV.
///
/// Sincronia: Supabase Realtime Broadcast (projeto SagradaFamilia, o
/// mesmo dos outros apps do Eder), canal `santo-terco-tv-<codigo>`,
/// chave pública anon. Nenhuma tabela é usada e nenhum dado pessoal
/// passa pelo canal — só o estado da apresentação.
///
/// O app continua 100% offline para rezar: a rede só é usada quando o
/// usuário conecta à TV, e falha de rede nunca trava a oração.
enum EstadoTv { desconectado, conectando, conectado, erro }

/// Valida o código digitado (6 dígitos, espaços ignorados).
String? normalizarCodigo(String entrada) {
  final digitos = entrada.replaceAll(RegExp(r'\D'), '');
  if (digitos.length != 6) return null;
  return digitos;
}

/// Extrai o código de pareamento do conteúdo de um QR code.
/// Formato: `santo-terco-tv:483920`. Qualquer outra coisa é inválida.
String? codigoDoQr(String conteudo) {
  final m = RegExp(r'^santo-terco-tv:(\d{6})$').firstMatch(conteudo.trim());
  return m?.group(1);
}

class TvReceptor extends ChangeNotifier {
  static final TvReceptor instance = TvReceptor._();
  TvReceptor._();

  static const _supabaseUrl = 'https://dserlvoczufaiiapixst.supabase.co';
  // Chave pública (anon), a mesma embutida nos outros apps do Eder.
  // Quem protege os dados são as políticas RLS; aqui ela só autoriza o
  // canal de mensagens. Nunca colocar a service_role no app.
  static const _supabaseAnon = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImRzZXJsdm9jenVmYWlpYXBpeHN0Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTY4MjU0MTUsImV4cCI6MjExMjQwMTQxNX0.ZSDA-yE-LpEraQjwNgvWY5FWXSpQHlKxYz54lqdVFdE';
  static const urlPaginaTv = 'https://ederdandan.github.io/santo-terco/';

  EstadoTv estado = EstadoTv.desconectado;
  String? codigo;
  String? mensagemErro;
  DateTime? _ultimaViva;

  WebSocket? _ws;
  StreamSubscription<dynamic>? _sub;
  Timer? _heartbeat;
  Timer? _timeoutPing;
  int _ref = 0;
  int _seq = 0;
  bool _ouvindoController = false;
  String? _ultimoEstadoJson;

  bool get conectado => estado == EstadoTv.conectado;

  /// TV respondeu recentemente (sinal de vida a cada 20 s da página).
  bool get tvViva =>
      conectado &&
      _ultimaViva != null &&
      DateTime.now().difference(_ultimaViva!).inSeconds < 50;

  String get _topico => 'realtime:santo-terco-tv-$codigo';

  void _garantirListener() {
    if (_ouvindoController) return;
    _ouvindoController = true;
    TercoController.instance.addListener(_aoMudarPasso);
  }

  void _aoMudarPasso() {
    if (!conectado) return;
    enviarEstadoAtual();
  }

  /// Conecta com o código mostrado na TV. Retorna true se a TV respondeu
  /// ao ping de pareamento; false com [mensagemErro] preenchida.
  Future<bool> conectar(String codigoBruto) async {
    final cod = normalizarCodigo(codigoBruto);
    if (cod == null) {
      estado = EstadoTv.erro;
      mensagemErro = 'O código tem 6 dígitos. Confira o número na TV.';
      notifyListeners();
      return false;
    }
    await desconectar(avisarTv: false);
    _garantirListener();
    codigo = cod;
    estado = EstadoTv.conectando;
    mensagemErro = null;
    notifyListeners();

    final completer = Completer<bool>();
    try {
      final wsUrl =
          '${_supabaseUrl.replaceFirst('https://', 'wss://')}'
          '/realtime/v1/websocket?apikey=$_supabaseAnon&vsn=1.0.0';
      _ws = await WebSocket.connect(wsUrl).timeout(
        const Duration(seconds: 12),
      );
    } catch (_) {
      estado = EstadoTv.erro;
      mensagemErro =
          'Sem conexão com a internet. O celular e a TV precisam estar '
          'online para esse modo — a oração continua normal sem a TV.';
      notifyListeners();
      return false;
    }

    _sub = _ws!.listen(
      (dados) => _aoReceber(dados, completer),
      onDone: () => _aoFechar(completer),
      onError: (_) => _aoFechar(completer),
      cancelOnError: true,
    );
    _enviarBruto({
      'topic': _topico,
      'event': 'phx_join',
      'payload': {
        'config': {
          'broadcast': {'self': false, 'ack': false},
          'presence': {'key': ''},
          'private': false,
        },
        'access_token': _supabaseAnon,
      },
      'ref': '${++_ref}',
    });
    _heartbeat?.cancel();
    _heartbeat = Timer.periodic(const Duration(seconds: 20), (_) {
      _enviarBruto({
        'topic': 'phoenix',
        'event': 'heartbeat',
        'payload': <String, dynamic>{},
        'ref': '${++_ref}',
      });
    });
    _timeoutPing = Timer(const Duration(seconds: 10), () {
      if (!completer.isCompleted) {
        estado = EstadoTv.erro;
        mensagemErro =
            'A TV não respondeu. Confira o código, se a página continua '
            'aberta na TV e se os dois estão na internet.';
        notifyListeners();
        completer.complete(false);
        desconectar(avisarTv: false);
      }
    });
    return completer.future;
  }

  void _aoReceber(dynamic dados, Completer<bool> completer) {
    Map<String, dynamic> m;
    try {
      m = jsonDecode(dados as String) as Map<String, dynamic>;
    } catch (_) {
      return;
    }
    final evento = m['event'] as String?;
    if (evento == 'phx_reply') {
      final payload = m['payload'] as Map<String, dynamic>?;
      if (payload?['status'] == 'ok' && estado == EstadoTv.conectando) {
        // Entrou no canal: pergunta se a TV está do outro lado.
        _broadcast('ping', {'id': '${Random().nextInt(1 << 30)}'});
      }
      return;
    }
    if (evento != 'broadcast') return;
    final payload = m['payload'] as Map<String, dynamic>?;
    final ev = payload?['event'] as String?;
    if (ev == 'pong') {
      _ultimaViva = DateTime.now();
      if (estado != EstadoTv.conectado) {
        estado = EstadoTv.conectado;
        mensagemErro = null;
        notifyListeners();
        enviarEstadoAtual(forcar: true);
      }
      _timeoutPing?.cancel();
      if (!completer.isCompleted) completer.complete(true);
    } else if (ev == 'tv-viva') {
      _ultimaViva = DateTime.now();
    }
  }

  void _aoFechar(Completer<bool>? completer) {
    _heartbeat?.cancel();
    if (estado == EstadoTv.conectado || estado == EstadoTv.conectando) {
      estado = EstadoTv.erro;
      mensagemErro =
          'A conexão com a TV caiu. A oração continua normal; '
          'conecte de novo quando quiser.';
      notifyListeners();
    }
    if (completer != null && !completer.isCompleted) {
      completer.complete(false);
    }
  }

  Future<void> desconectar({bool avisarTv = true}) async {
    _timeoutPing?.cancel();
    _heartbeat?.cancel();
    if (avisarTv && conectado) _broadcast('desconectar', {});
    await _sub?.cancel();
    _sub = null;
    try {
      await _ws?.close();
    } catch (_) {}
    _ws = null;
    _ultimoEstadoJson = null;
    if (estado != EstadoTv.erro) estado = EstadoTv.desconectado;
    notifyListeners();
  }

  void _enviarBruto(Map<String, dynamic> msg) {
    try {
      _ws?.add(jsonEncode(msg));
    } catch (_) {
      // Rede falhou: a oração não pode travar por causa da TV.
    }
  }

  void _broadcast(String evento, Map<String, dynamic> payload) {
    _enviarBruto({
      'topic': _topico,
      'event': 'broadcast',
      'payload': {'type': 'broadcast', 'event': evento, 'payload': payload},
      'ref': '${++_ref}',
    });
  }

  /// Envia o estado atual da apresentação, se mudou desde o último envio.
  void enviarEstadoAtual({bool forcar = false}) {
    if (!conectado) return;
    final estadoAtual = montarEstado(TercoController.instance);
    final json = jsonEncode(estadoAtual);
    if (!forcar && json == _ultimoEstadoJson) return;
    _ultimoEstadoJson = json;
    _broadcast('estado', estadoAtual);
  }

  /// Monta o estado da apresentação a partir do controlador — a mesma
  /// linguagem visual do Modo TV por espelhamento (v1.3.0).
  @visibleForTesting
  Map<String, dynamic> montarEstado(TercoController c) {
    final repo = Repository.instance;
    if (!c.ativo || c.passos.isEmpty) {
      return {'seq': ++_seq, 'aguardando': true, 'devocao': 'Santo Terço'};
    }
    final passo = c.passoAtual;
    final misterio = passo.misterioId == null
        ? null
        : repo.misterioPorId(passo.misterioId!);
    final imagem = c.imagemAtual();
    final oracao = repo.oracoes[passo.oracaoId];
    final ehAnuncio =
        passo.fase == 'dezena' &&
        passo.oracaoId == 'pai_nosso' &&
        misterio != null;

    String? proximaImagem;
    if (passo.misterioId != null && passo.conta > 0) {
      final lista = repo.imagensDe(passo.misterioId!);
      if (lista.length > 1) {
        // Mesma chave da imagemAtual(): ids curtos (goz_1) no sorteio.
        final misterioAtual = repo.misterioPorId(passo.misterioId!);
        const curto = {
          'gozosos': 'goz',
          'dolorosos': 'dol',
          'gloriosos': 'glo',
          'luminosos': 'lum',
        };
        final ordem =
            c.ordemImagens[passo.misterioId!] ??
            (misterioAtual == null
                ? null
                : c.ordemImagens['${curto[misterioAtual.grupo]}_${misterioAtual.numero}']) ??
            List.generate(lista.length, (i) => i);
        final pos = posicaoImagem(passo.conta + 1, lista.length);
        if (pos < ordem.length) {
          proximaImagem = lista[ordem[pos].clamp(0, lista.length - 1)].arquivo;
        }
      }
    }

    final obra = imagem == null
        ? ''
        : [
            imagem.obra,
            if (imagem.artista.isNotEmpty) imagem.artista,
            if (imagem.ano != null) '${imagem.ano}',
          ].where((s) => s.isNotEmpty).join(' · ');

    return {
      'seq': ++_seq,
      'devocao': nomeDevocao(c.tipo, c.grupo),
      'transicao': c.aguardandoTransicao,
      'proximoGrupo': c.proximoGrupoTransicao == null
          ? null
          : nomeGrupoPt(c.proximoGrupoTransicao!),
      'anuncio': ehAnuncio
          ? {
              'rotulo':
                  '${misterio.numero}º mistério ${nomeGrupoPt(misterio.grupo)}',
              'titulo': misterio.titulo,
              'detalhe': '${misterio.referencia} · Fruto: ${misterio.fruto}',
            }
          : null,
      'subtitulo': misterio != null
          ? '${passo.dezena}ª dezena · Mistérios ${nomeGrupoPt(misterio.grupo)}'
          : nomeDevocao(c.tipo, c.grupo),
      'titulo':
          misterio?.titulo ??
          passo.tituloExtra ??
          oracao?.titulo ??
          nomeDevocao(c.tipo, c.grupo),
      'contaNome': passo.tituloExtra ?? oracao?.titulo ?? 'Conta',
      'conta': passo.conta,
      'totalContas': passo.totalContas,
      'secao': passo.secao,
      'totalSecoes': passo.totalSecoes,
      'imagem': Settings.instance.mostrarPinturas ? imagem?.arquivo : null,
      'meditacao': Settings.instance.meditacaoMontfort
          ? repo.meditacaoPara(passo, c.tipo)?.texto
          : null,
      'meditacaoRotulo': Settings.instance.meditacaoMontfort
          ? repo.meditacaoPara(passo, c.tipo)?.rotulo
          : null,
      'meditacaoIa':
          Settings.instance.meditacaoMontfort &&
          (repo.meditacaoPara(passo, c.tipo)?.ia ?? false),
      'proximaImagem': proximaImagem,
      'obra': obra,
    };
  }

  /// Avisa a TV que a oração concluiu (tela de Amém).
  void enviarConclusao() {
    if (!conectado) return;
    _broadcast('estado', {
      'seq': ++_seq,
      'concluido': true,
      'devocao': nomeDevocao(
        TercoController.instance.tipo,
        TercoController.instance.grupo,
      ),
    });
    _ultimoEstadoJson = null;
  }
}
