import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import '../engine/terco.dart';

/// Handler do audio_service: foreground service, MediaSession e notificação.
///
/// Volume com a tela APAGADA (recurso central do app): quem recebe as
/// teclas é a sessão de mídia do Android. Para isso funcionar, três
/// peças precisam existir ao mesmo tempo (v1.0.5; antes faltavam as três
/// e o volume só funcionava com a tela acesa, via MainActivity):
///
/// 1. [androidAdjustRemoteVolume] sobrescrito — é o callback que o
///    plugin chama quando o VolumeProviderCompat recebe onAdjustVolume.
///    Volume+ avança um passo, Volume− volta um passo.
/// 2. [androidPlaybackInfo] publicado como [RemoteAndroidPlaybackInfo]
///    (relative) enquanto o terço está em andamento. Sem isso a sessão
///    fica em playback local e as teclas vão para o volume do sistema.
/// 3. Sessão ativa e "tocando" desde o início do terço: mediaItem +
///    playbackState playing/ready, com o foreground service e a
///    notificação "Terço em andamento" de pé. Ao sair/concluir, volta
///    para [LocalAndroidPlaybackInfo] e estado idle, para o volume do
///    celular voltar ao normal (regra da spec).
///
/// Com a tela acesa, a MainActivity também intercepta as teclas. O
/// debounce compartilhado de 250 ms do [TercoController] (avancar/voltar)
/// garante que um mesmo aperto nunca avance duas vezes, venha ele da
/// Activity, da sessão de mídia ou dos dois.
class TercoAudioHandler extends BaseAudioHandler {
  final TercoController controller;
  final DateTime Function() _agora;

  TercoAudioHandler(this.controller, {DateTime Function()? agora})
      : _agora = agora ?? DateTime.now {
    controller.addListener(_aoMudarController);
    if (controller.ativo) ativarSessao();
  }

  bool _sessaoAtiva = false;
  DateTime _ultimoVolumeRemoto = DateTime.fromMillisecondsSinceEpoch(0);

  /// Volume "virtual" da sessão remota. Não é o volume do celular: é só
  /// o valor que a sessão declara ao Android. Começa no meio da escala
  /// para haver margem nos dois sentidos.
  static const int volumeMaximoRemoto = 100;
  int _volumeRemoto = 50;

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
    // Se o terço já estava em andamento quando o serviço subiu (init
    // lento), a sessão precisa nascer ativa e remota mesmo assim.
    if (controller.ativo) handler.ativarSessao();
    return handler;
  }

  void _aoMudarController() {
    if (controller.ativo && !_sessaoAtiva) {
      ativarSessao();
    } else if (!controller.ativo && _sessaoAtiva) {
      desativarSessao();
    }
  }

  /// Publica a sessão como remota e tocando. É isto que faz o Android
  /// entregar as teclas de volume ao app com a tela apagada e mantém o
  /// foreground service com a notificação visível.
  void ativarSessao() {
    _sessaoAtiva = true;
    try {
      androidPlaybackInfo.add(RemoteAndroidPlaybackInfo(
        volumeControlType: AndroidVolumeControlType.relative,
        maxVolume: volumeMaximoRemoto,
        volume: _volumeRemoto,
      ));
      if (mediaItem.value == null && controller.passos.isNotEmpty) {
        final passo = controller.passoAtual;
        mediaItem.add(MediaItem(
          id: 'terco-${controller.indice}',
          album: nomeDevocao(controller.tipo, controller.grupo),
          title: passo.tituloExtra ?? 'Santo Terço',
          artist: 'Santo Terço',
          duration: const Duration(seconds: 18),
        ));
      }
      playbackState.add(playbackState.value.copyWith(
        controls: const [
          MediaControl.skipToPrevious,
          MediaControl.pause,
          MediaControl.skipToNext,
        ],
        androidCompactActionIndices: const [0, 1, 2],
        playing: true,
        processingState: AudioProcessingState.ready,
        updatePosition: Duration(seconds: controller.indice),
      ));
    } catch (e) {
      debugPrint('AudioService: ativarSessao falhou: $e');
    }
  }

  /// Encerra a sessão remota: volume do celular volta ao normal e a
  /// notificação some (estado idle desliga a notificação do plugin).
  void desativarSessao() {
    _sessaoAtiva = false;
    try {
      androidPlaybackInfo.add(LocalAndroidPlaybackInfo());
      playbackState.add(playbackState.value.copyWith(
        controls: const [],
        playing: false,
        processingState: AudioProcessingState.idle,
      ));
    } catch (e) {
      debugPrint('AudioService: desativarSessao falhou: $e');
    }
  }

  bool get sessaoAtiva => _sessaoAtiva;

  void atualizarMidia(
      {required String titulo,
      required String album,
      String? arteUri,
      required int indice,
      required int total}) {
    try {
      // Garante a sessão remota/ativa já no primeiro passo, sem depender
      // só da troca de passo seguinte.
      if (controller.ativo && !_sessaoAtiva) ativarSessao();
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

  bool _debounceVolumeRemoto() {
    final agora = _agora();
    if (agora.difference(_ultimoVolumeRemoto).inMilliseconds < 250) {
      return false;
    }
    _ultimoVolumeRemoto = agora;
    return true;
  }

  /// Teclas de volume com a tela apagada (VolumeProviderCompat).
  /// Volume+ avança um passo; Volume− volta um passo. Sem terço ativo,
  /// não faz nada. O debounce de 250 ms é o da spec, somado ao debounce
  /// compartilhado do controller.
  @override
  Future<void> androidAdjustRemoteVolume(
      AndroidVolumeDirection direction) async {
    if (!controller.ativo) return;
    if (direction == AndroidVolumeDirection.same) return;
    if (!_debounceVolumeRemoto()) return;
    if (direction == AndroidVolumeDirection.raise) {
      _volumeRemoto = (_volumeRemoto + 1).clamp(0, volumeMaximoRemoto);
      await controller.avancar();
    } else if (direction == AndroidVolumeDirection.lower) {
      _volumeRemoto = (_volumeRemoto - 1).clamp(0, volumeMaximoRemoto);
      await controller.voltar();
    }
  }

  /// Alguns aparelhos entregam o volume como valor absoluto mesmo em
  /// sessão relativa. Mapeia a direção pela comparação com o volume
  /// virtual atual, com o mesmo debounce.
  @override
  Future<void> androidSetRemoteVolume(int volumeIndex) async {
    if (!controller.ativo) return;
    if (volumeIndex == _volumeRemoto) return;
    final subiu = volumeIndex > _volumeRemoto;
    _volumeRemoto = volumeIndex.clamp(0, volumeMaximoRemoto);
    if (!_debounceVolumeRemoto()) return;
    if (subiu) {
      await controller.avancar();
    } else {
      await controller.voltar();
    }
  }

  @override
  Future<void> play() async {
    TercoController.instance.retomarGuiado();
    if (controller.ativo) {
      ativarSessao();
    } else {
      playbackState.add(playbackState.value.copyWith(playing: true));
    }
  }

  @override
  Future<void> pause() async {
    TercoController.instance.pausarGuiado();
    // Mantém o playback remoto publicado: mesmo pausado (modo guiado),
    // as teclas de volume continuam chegando ao app com a tela apagada.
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
    desativarSessao();
  }

  @override
  Future<void> onTaskRemoved() async {
    // Mantém o progresso salvo; o serviço pode ser encerrado pelo sistema.
    await TercoController.instance.sairESalvar();
    desativarSessao();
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
