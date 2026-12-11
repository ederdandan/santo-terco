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
import 'ui/screens/historico.dart';
import 'ui/screens/home.dart';
import 'ui/screens/imagem_cheia.dart';
import 'ui/screens/prayer.dart';
import 'ui/widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(
      [DeviceOrientation.portraitUp, DeviceOrientation.portraitDown]);
  await Repository.instance.load();
  await Settings.instance.load();
  await FeedbackService.instance.init();
  await TtsService.instance.init();
  TercoAudioHandler? audioHandler;
  try {
    audioHandler = await TercoAudioHandler.init(TercoController.instance);
  } catch (_) {}
  // Feedback por passo: vibração + som (+ narração no modo guiado).
  TercoController.instance.onPasso = (passo) async {
    await FeedbackService.instance.vibrar(passo);
    await FeedbackService.instance.tocarSom(passo);
    final c = TercoController.instance;
    if (c.modo == ModoOracao.guiado &&
        Settings.instance.narracao &&
        passo.oracaoId != 'livre') {
      final texto =
          Repository.instance.oracoes[passo.oracaoId]?.texto ?? '';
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
    audioHandler?.atualizarMidia(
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
  runApp(const SantoTercoApp());
}

class SantoTercoApp extends StatelessWidget {
  const SantoTercoApp({super.key});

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
            initialRoute: '/',
            routes: {
              '/': (_) => const HomeScreen(),
              '/terco': (_) => const PrayerScreen(),
              '/conclusao': (_) => const ConclusaoScreen(),
              '/ajustes': (_) => const AjustesScreen(),
              '/historico': (_) => const HistoricoScreen(),
              '/imagem': (_) => const ImagemCheiaScreen(),
            },
          ),
        );
      },
    );
  }
}

/// Liga/desliga o WakeLock conforme o modo e a tela.
Future<void> aplicarWakeLock() async {
  final c = TercoController.instance;
  final manter = c.ativo &&
      (c.modo == ModoOracao.toque ||
          (c.modo == ModoOracao.guiado && !c.bolso));
  try {
    if (manter) {
      await WakelockPlus.enable();
    } else {
      await WakelockPlus.disable();
    }
  } catch (_) {}
}
