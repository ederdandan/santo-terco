import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santo_terco/data/repository.dart';
import 'package:santo_terco/engine/terco.dart';
import 'package:santo_terco/hardware/audio_handler.dart';

/// Simulação do volume com a tela apagada (v1.0.5), sem emulador:
/// prova a lógica que o Android aciona via VolumeProviderCompat —
/// androidAdjustRemoteVolume — e a publicação da sessão remota.
/// Não prova o roteamento das teclas no aparelho real; isso é
/// validação do Eder no POCO.
void main() {
  final controller = TercoController.instance;
  var agora = DateTime(2026, 12, 11, 6, 54);
  late TercoAudioHandler handler;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    await Repository.instance.load();
    await Settings.instance.load();
  });

  setUp(() {
    agora = DateTime(2026, 12, 11, 6, 54);
    handler = TercoAudioHandler(controller, agora: () => agora);
  });

  Future<void> iniciar() => controller.iniciar(
      tipo: TipoTerco.mariano, grupo: 'luminosos', modo: ModoOracao.volume);

  /// O debounce compartilhado do controller usa o relógio real.
  Future<void> esperarDebounce() async {
    agora = agora.add(const Duration(milliseconds: 300));
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }

  test('iniciar o terço publica sessão remota tocando; sair volta a local',
      () async {
    await iniciar();
    expect(handler.sessaoAtiva, isTrue);
    final info = handler.androidPlaybackInfo.value;
    expect(info, isA<RemoteAndroidPlaybackInfo>());
    final remoto = info as RemoteAndroidPlaybackInfo;
    expect(remoto.volumeControlType, AndroidVolumeControlType.relative);
    expect(remoto.maxVolume, TercoAudioHandler.volumeMaximoRemoto);
    expect(handler.playbackState.value.playing, isTrue);
    expect(handler.playbackState.value.processingState,
        AudioProcessingState.ready);
    expect(handler.mediaItem.value, isNotNull);

    await controller.sairESalvar();
    expect(handler.sessaoAtiva, isFalse);
    expect(handler.androidPlaybackInfo.value, isA<LocalAndroidPlaybackInfo>());
    expect(handler.playbackState.value.playing, isFalse);
    expect(handler.playbackState.value.processingState,
        AudioProcessingState.idle);
  });

  test('concluir o terço também restaura o volume local', () async {
    await iniciar();
    expect(handler.androidPlaybackInfo.value,
        isA<RemoteAndroidPlaybackInfo>());
    await controller.concluir();
    expect(handler.androidPlaybackInfo.value, isA<LocalAndroidPlaybackInfo>());
    expect(handler.playbackState.value.processingState,
        AudioProcessingState.idle);
  });

  test('Volume+ avança exatamente um passo e Volume− volta um', () async {
    await iniciar();
    expect(controller.indice, 0);
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
    expect(controller.indice, 1);
    await esperarDebounce();
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
    expect(controller.indice, 2);
    await esperarDebounce();
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.lower);
    expect(controller.indice, 1);
    await controller.sairESalvar();
  });

  test('sem terço ativo, volume remoto não avança', () async {
    await iniciar();
    await controller.sairESalvar();
    final indice = controller.indice;
    await esperarDebounce();
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.lower);
    expect(controller.indice, indice);
    expect(controller.ativo, isFalse);
  });

  test('debounce de 250 ms barra o clique duplo', () async {
    await iniciar();
    // Dois Volume+ no mesmo instante: só um passo.
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
    expect(controller.indice, 1);
    // Depois da janela de 250 ms, avança de novo.
    await esperarDebounce();
    await handler.androidAdjustRemoteVolume(AndroidVolumeDirection.raise);
    expect(controller.indice, 2);
    await controller.sairESalvar();
  });
}
