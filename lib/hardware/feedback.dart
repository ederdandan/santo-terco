import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:vibration/vibration.dart';
import '../data/models.dart';
import '../engine/terco.dart';

/// Vibração e sons por passo, conforme a spec.
class FeedbackService {
  static final FeedbackService instance = FeedbackService._();
  FeedbackService._();

  AudioPlayer? _tic;
  AudioPlayer? _sino;
  AudioPlayer? _sinoTriplo;
  bool _iniciado = false;

  Future<void> init() async {
    if (_iniciado) return;
    _iniciado = true;
    try {
      _tic = AudioPlayer()..setAsset('assets/sounds/tic.wav');
      _sino = AudioPlayer()..setAsset('assets/sounds/sino.wav');
      _sinoTriplo = AudioPlayer()..setAsset('assets/sounds/sino_triplo.wav');
    } catch (_) {}
  }

  Future<void> vibrar(Passo passo) async {
    if (!Settings.instance.vibracao) return;
    try {
      final tem = await Vibration.hasVibrator();
      if (tem != true) return;
      switch (passo.feedback) {
        case 'curto':
          await Vibration.vibrate(duration: 60);
          break;
        case 'curto_duplo':
          await Vibration.vibrate(pattern: [0, 60, 80, 60]);
          break;
        case 'longo':
          await Vibration.vibrate(duration: 450);
          break;
        case 'sino':
          await Vibration.vibrate(pattern: [0, 450, 120, 450]);
          break;
        case 'conclusao':
          await Vibration.vibrate(pattern: [0, 300, 150, 300, 150, 700]);
          break;
      }
    } catch (_) {}
  }

  Future<void> tocarSom(Passo passo) async {
    if (!Settings.instance.sons) return;
    try {
      if (passo.feedback == 'curto' || passo.feedback == 'curto_duplo') {
        await _tic?.seek(Duration.zero);
        await _tic?.play();
      } else if (passo.feedback == 'sino') {
        await _sino?.seek(Duration.zero);
        await _sino?.play();
      }
    } catch (_) {}
  }

  Future<void> tocarSinoTriplo() async {
    try {
      if (Settings.instance.sons) {
        await _sinoTriplo?.seek(Duration.zero);
        await _sinoTriplo?.play();
      }
      if (Settings.instance.vibracao) {
        final tem = await Vibration.hasVibrator();
        if (tem == true) {
          await Vibration.vibrate(pattern: [0, 300, 150, 300, 150, 700]);
        }
      }
    } catch (_) {}
  }

  Future<void> tocarTic() async {
    if (!Settings.instance.sons) return;
    try {
      await _tic?.seek(Duration.zero);
      await _tic?.play();
    } catch (_) {}
  }
}

/// Canal nativo: interceptação das teclas de volume na MainActivity
/// e isenção de otimização de bateria.
class VolumeCanal {
  static const _canal = MethodChannel('santo_terco/volume');
  static bool _ouvindo = false;

  static Future<void> setAtivo(bool ativo) async {
    try {
      await _canal.invokeMethod('setAtivo', {'ativo': ativo});
    } catch (_) {}
  }

  static void ouvir(void Function(String acao) onAcao) {
    if (_ouvindo) return;
    _ouvindo = true;
    _canal.setMethodCallHandler((call) async {
      if (call.method == 'volumeUp') {
        onAcao('up');
      } else if (call.method == 'volumeDown') {
        onAcao('down');
      }
    });
  }

  /// Versão do pacote instalado (versionName), lida do Android.
  /// Null se a leitura falhar — a UI mostra só "Santo Terço", sem número.
  static Future<String?> versaoApp() async {
    try {
      final r = await _canal.invokeMethod<String>('versaoApp');
      final v = r?.trim();
      return (v == null || v.isEmpty) ? null : v;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> bateriaIsenta() async {
    try {
      final r = await _canal.invokeMethod<bool>('bateriaIsenta');
      return r ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> pedirIsencaoBateria() async {
    try {
      await _canal.invokeMethod('pedirIsencaoBateria');
    } catch (_) {}
  }
}
