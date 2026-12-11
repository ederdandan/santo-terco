import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import '../engine/terco.dart';

/// Handler do audio_service: foreground service, MediaSession e notificação.
/// Os botões da notificação e da tela de bloqueio chamam avançar/voltar.
/// O volume remoto com a tela apagada chega por [adjustVolume].
class TercoAudioHandler extends BaseAudioHandler {
  final TercoController controller;
  TercoAudioHandler(this.controller);

  static Future<TercoAudioHandler> init(TercoController controller) async {
    final handler = TercoAudioHandler(controller);
    try {
      await AudioService.init(
        builder: () => handler,
        config: AudioServiceConfig(
          androidNotificationChannelId: 'br.ederssilva.santoterco.terco',
          androidNotificationChannelName: 'Terço em andamento',
          androidNotificationOngoing: true,
          androidNotificationIcon: 'mipmap/ic_launcher',
          androidStopForegroundOnPause: false,
        ),
      );
    } catch (e) {
      debugPrint('AudioService não iniciou: $e');
    }
    return handler;
  }

  void atualizarMidia(
      {required String titulo,
      required String album,
      String? arteUri,
      required int indice,
      required int total}) {
    try {
      mediaItem.add(MediaItem(
        id: 'terco-$indice',
        album: album,
        title: titulo,
        artist: 'Santo Terço',
        artUri: arteUri == null ? null : Uri.parse(arteUri),
        duration: const Duration(seconds: 18),
      ));
      playbackState.add(playbackState.value.copyWith(
        controls: const [
          MediaControl.skipToPrevious,
          MediaControl.pause,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        playing: true,
        processingState: AudioProcessingState.ready,
        updatePosition: Duration(seconds: indice),
      ));
    } catch (_) {}
  }

  @override
  Future<void> play() async {
    TercoController.instance.retomarGuiado();
    playbackState.add(playbackState.value.copyWith(playing: true));
  }

  @override
  Future<void> pause() async {
    TercoController.instance.pausarGuiado();
    playbackState.add(playbackState.value.copyWith(playing: false));
  }

  @override
  Future<void> skipToNext() async {
    await TercoController.instance.avancar();
  }

  @override
  Future<void> skipToPrevious() async {
    await TercoController.instance.voltar();
  }

  @override
  Future<void> stop() async {
    await TercoController.instance.sairESalvar();
    playbackState.add(playbackState.value
        .copyWith(processingState: AudioProcessingState.idle, playing: false));
  }

  @override
  Future<void> onTaskRemoved() async {
    // Mantém o progresso salvo; o serviço pode ser encerrado pelo sistema.
    await TercoController.instance.sairESalvar();
  }

  @override
  Future<void> customAction(String name, [Map<String, dynamic>? extras]) async {
    if (name == 'avancar') {
      await TercoController.instance.avancar();
    } else if (name == 'voltar') {
      await TercoController.instance.voltar();
    } else if (name == 'pausar') {
      TercoController.instance.pausarGuiado();
    }
  }
}
