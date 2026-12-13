import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'data/repository.dart';
import 'engine/terco.dart';
import 'hardware/audio_handler.dart';
import 'hardware/feedback.dart';
import 'hardware/tts_service.dart';
import 'theme/theme.dart';
import 'ui/screens/ajustes.dart';
import 'ui/screens/conclusao.dart';
import 'ui/screens/conectar_tv.dart';
import 'ui/screens/devocoes.dart';
import 'ui/screens/galeria.dart';
import 'ui/screens/historico.dart';
import 'ui/screens/rosario.dart';
import 'ui/screens/home.dart';
import 'ui/screens/imagem_cheia.dart';
import 'ui/screens/prayer.dart';
import 'ui/widgets/common.dart';

/// Inicializador do app. Recebe a lista de avisos (falhas de recursos
/// opcionais) e lança exceção apenas se algo essencial falhar.
typedef InicializadorApp = Future<void> Function(List<String> avisos);

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  // Qualquer erro de widget vira tela visível com a mensagem, nunca
  // tela preta muda — o Eder consegue fotografar e mandar o erro.
  ErrorWidget.builder = (details) => Material(
        color: pergaminho.fundo,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('✝',
                    style: TextStyle(fontSize: 36, color: Color(0xFFB8860B))),
                const SizedBox(height: 12),
                const Text('Algo deu errado no Santo Terço',
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2C221E))),
                const SizedBox(height: 12),
                Expanded(
                  child: SingleChildScrollView(
                    child: SelectableText(
                      '${details.exception}',
                      style: const TextStyle(
                          fontSize: 14, color: Color(0xFF5C4D44)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('ERRO FLUTTER: ${details.exception}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('ERRO NÃO TRATADO: $error\n$stack');
    return true;
  };

  // v1.0.3: runApp IMEDIATO. Antes, main() fazia await em tudo (dados,
  // configurações, sons, TTS e AudioService) antes do runApp; se qualquer
  // um travasse — o suspeito principal era o AudioService.init() sem o
  // service declarado no manifesto, aguardando um serviço que nunca sobe —
  // o resultado era tela preta sem diálogo de crash. Agora a primeira tela
  // (carregamento em pergaminho) aparece na hora e a inicialização roda
  // depois, cada passo com try/catch e timeout.
  runApp(const SantoTercoApp());
}

TercoAudioHandler? _audioHandler;
bool _callbacksLigados = false;

/// Roda um passo opcional com timeout: falha ou travamento vira aviso
/// visível e nunca bloqueia a entrada no app.
Future<void> passoOpcional(
  String nome,
  Future<void> Function() passo,
  List<String> avisos, {
  Duration limite = const Duration(seconds: 5),
}) async {
  try {
    await passo().timeout(limite);
  } on TimeoutException {
    avisos.add('$nome não respondeu em ${limite.inSeconds} s e foi ignorado.');
    debugPrint('INICIALIZAÇÃO: $nome estourou o timeout de $limite');
  } catch (e, stack) {
    // Aviso curto e legível na tela; o detalhe completo vai para o log.
    // (v1.0.3 despejou o stack trace inteiro no diálogo do Eder.)
    avisos.add('$nome não iniciou e foi ignorado.');
    debugPrint('INICIALIZAÇÃO: $nome falhou: $e\n$stack');
  }
}

/// Inicialização real, executada depois do primeiro frame.
Future<void> inicializarApp(List<String> avisos) async {
  await passoOpcional(
    'Orientação da tela',
    () => SystemChrome.setPreferredOrientations(
        [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]),
    avisos,
    limite: const Duration(seconds: 2),
  );

  // Essencial: sem orações e mistérios não há terço. Se falhar, a tela
  // de erro mostra a mensagem em vez de tela preta.
  try {
    await Repository.instance
        .load()
        .timeout(const Duration(seconds: 10));
  } catch (e) {
    throw Exception(
        'Falha ao carregar as orações e os mistérios '
        '(assets/data/oracoes.json e misterios.json): $e');
  }

  await passoOpcional('Configurações', Settings.instance.load, avisos);
  await passoOpcional('Sons e vibração', FeedbackService.instance.init, avisos);
  await passoOpcional('Narração (TTS)', TtsService.instance.init, avisos);

  // Áudio em segundo plano / MediaSession: opcional para abrir o app.
  // Se o init demorar além do timeout mas concluir depois, o handler
  // ainda é aproveitado pelo callback de passos.
  final audioFuture = TercoAudioHandler.init(TercoController.instance);
  unawaited(audioFuture.then((h) => _audioHandler = h).catchError((Object e) {
    debugPrint('INICIALIZAÇÃO: AudioService falhou depois: $e');
    return TercoAudioHandler(TercoController.instance);
  }));
  await passoOpcional('Áudio em segundo plano', () async {
    _audioHandler = await audioFuture;
  }, avisos);

  _ligarCallbacks();
}

void _ligarCallbacks() {
  if (_callbacksLigados) return;
  _callbacksLigados = true;
  // Feedback por passo: vibração + som (+ narração no modo guiado).
  TercoController.instance.onPasso = (passo) async {
    await FeedbackService.instance.vibrar(passo);
    await FeedbackService.instance.tocarSom(passo);
    final c = TercoController.instance;
    if (c.modo == ModoOracao.guiado &&
        Settings.instance.narracao &&
        passo.oracaoId != 'livre') {
      var texto =
          Repository.instance.oracoes[passo.oracaoId]?.texto ?? '';
      if (Settings.instance.lerMeditacaoGuiado &&
          Settings.instance.meditacaoMontfort) {
        final med = Repository.instance.meditacaoPara(passo, c.tipo);
        if (med != null) texto = '${med.texto} $texto';
      }
      if (texto.isNotEmpty) {
        await TtsService.instance
            .falar(texto, velocidade: Settings.instance.velocidadeNaracao);
      }
    }
    // Atualiza a MediaSession / notificação.
    final misterio = passo.misterioId == null
        ? null
        : Repository.instance.misterioPorId(passo.misterioId!);
    final titulo = misterio?.titulo ??
        Repository.instance.oracoes[passo.oracaoId]?.titulo ??
        'Santo Terço';
    final pos = c.tipo == TipoTerco.livre
        ? 'Conta ${c.indice + 1} de ${c.tercoLivreTotal}'
        : passo.conta > 0
            ? '${passo.dezena}ª dezena, ${passo.conta}/10'
            : titulo;
    _audioHandler?.atualizarMidia(
      titulo: titulo,
      album: nomeDevocao(c.tipo, c.grupo),
      indice: c.indice,
      total: c.totalPassos,
    );
    debugPrint('Terço: $pos');
  };
  // Volume físico (tela acesa, via MainActivity) e fone.
  VolumeCanal.ouvir((acao) {
    final c = TercoController.instance;
    if (!c.ativo) return;
    if (acao == 'up') {
      c.avancar();
    } else {
      c.voltar();
    }
  });
}

class SantoTercoApp extends StatelessWidget {
  /// Injetável para testes de simulação da abertura; em produção usa
  /// [inicializarApp].
  final InicializadorApp? inicializar;
  const SantoTercoApp({super.key, this.inicializar});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Settings.instance,
      builder: (context, _) {
        final settings = Settings.instance;
        final cores = temas[settings.tema.clamp(0, 2)];
        return CoresScope(
          cores: cores,
          child: MaterialApp(
            title: 'Santo Terço',
            debugShowCheckedModeBanner: false,
            theme: temaApp(settings.tema, settings.tamanhoTexto),
            home: BootstrapScreen(inicializar: inicializar ?? inicializarApp),
            routes: {
              '/terco': (_) => const PrayerScreen(),
              '/conclusao': (_) => const ConclusaoScreen(),
              '/ajustes': (_) => const AjustesScreen(),
              '/historico': (_) => const HistoricoScreen(),
              '/imagem': (_) => const ImagemCheiaScreen(),
              '/devocoes': (_) => const DevocoesScreen(),
              '/rosario': (_) => const RosarioScreen(),
              '/galeria': (_) => const GaleriaScreen(),
              '/conectar-tv': (_) => const ConectarTvScreen(),
            },
          ),
        );
      },
    );
  }
}

enum _EstadoAbertura { carregando, pronto, erro }

/// Primeira tela: carregamento visível enquanto inicializa; erro
/// visível (fotografável) se o essencial falhar; avisos de recursos
/// opcionais em diálogo antes de entrar. Tela preta muda, nunca.
class BootstrapScreen extends StatefulWidget {
  final InicializadorApp inicializar;
  const BootstrapScreen({super.key, required this.inicializar});

  @override
  State<BootstrapScreen> createState() => _BootstrapScreenState();
}

class _BootstrapScreenState extends State<BootstrapScreen> {
  _EstadoAbertura _estado = _EstadoAbertura.carregando;
  String? _erro;
  List<String> _avisos = const [];
  bool _avisosMostrados = false;

  @override
  void initState() {
    super.initState();
    _iniciar();
  }

  Future<void> _iniciar() async {
    final avisos = <String>[];
    try {
      await widget.inicializar(avisos);
      if (!mounted) return;
      setState(() {
        _avisos = avisos;
        _estado = _EstadoAbertura.pronto;
      });
      if (avisos.isNotEmpty && !_avisosMostrados) {
        _avisosMostrados = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          showDialog<void>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('O app abriu com avisos'),
              content: SingleChildScrollView(
                child: SelectableText(avisos.join('\n\n')),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Continuar'),
                ),
              ],
            ),
          );
        });
      }
    } catch (e) {
      debugPrint('INICIALIZAÇÃO FALHOU: $e');
      if (!mounted) return;
      setState(() {
        _erro = '$e';
        _avisos = avisos;
        _estado = _EstadoAbertura.erro;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    switch (_estado) {
      case _EstadoAbertura.pronto:
        return const HomeScreen();
      case _EstadoAbertura.erro:
        return Scaffold(
          backgroundColor: pergaminho.fundo,
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('✝',
                      style:
                          TextStyle(fontSize: 40, color: Color(0xFFB8860B))),
                  const SizedBox(height: 12),
                  const Text('Não foi possível abrir o Santo Terço',
                      style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF2C221E))),
                  const SizedBox(height: 12),
                  const Text(
                      'Fotografe esta tela e mande para quem fez o app:',
                      style:
                          TextStyle(fontSize: 15, color: Color(0xFF5C4D44))),
                  const SizedBox(height: 12),
                  Expanded(
                    child: SingleChildScrollView(
                      child: SelectableText(
                        [_erro ?? 'Erro desconhecido', ..._avisos].join('\n\n'),
                        style: const TextStyle(
                            fontSize: 14, color: Color(0xFF2C221E)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        setState(() => _estado = _EstadoAbertura.carregando);
                        _iniciar();
                      },
                      child: const Text('Tentar de novo'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      case _EstadoAbertura.carregando:
        return const Scaffold(
          backgroundColor: Color(0xFFF9F5EB),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('✝',
                    style: TextStyle(fontSize: 48, color: Color(0xFFB8860B))),
                SizedBox(height: 16),
                Text('Santo Terço',
                    style: TextStyle(
                        fontFamily: 'Cormorant Garamond',
                        fontSize: 36,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF2C221E))),
                SizedBox(height: 24),
                CircularProgressIndicator(color: Color(0xFF6B1D2F)),
                SizedBox(height: 16),
                Text('Carregando…',
                    style: TextStyle(fontSize: 15, color: Color(0xFF5C4D44))),
              ],
            ),
          ),
        );
    }
  }
}

/// Liga/desliga o WakeLock conforme o modo e a tela.
Future<void> aplicarWakeLock() async {
  final c = TercoController.instance;
  final manter = c.ativo &&
      (c.tv ||
          c.modo == ModoOracao.toque ||
          (c.modo == ModoOracao.guiado && !c.bolso));
  try {
    if (manter) {
      await WakelockPlus.enable();
    } else {
      await WakelockPlus.disable();
    }
  } catch (_) {}
}
