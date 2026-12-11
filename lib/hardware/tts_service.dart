import 'package:flutter_tts/flutter_tts.dart';

/// Narração opcional via motor de voz do Android (TTS, pt-BR).
class TtsService {
  static final TtsService instance = TtsService._();
  TtsService._();

  final FlutterTts _tts = FlutterTts();
  bool _iniciado = false;
  bool vozDisponivel = false;

  Future<void> init() async {
    if (_iniciado) return;
    _iniciado = true;
    try {
      await _tts.setLanguage('pt-BR');
      await _tts.setSpeechRate(1.0);
      await _tts.setVolume(1.0);
      await _tts.setPitch(1.0);
      final vozes = await _tts.getVoices;
      if (vozes is List) {
        vozDisponivel =
            vozes.any((v) => (v as Map)['locale']?.toString().startsWith('pt') == true);
      }
    } catch (_) {
      vozDisponivel = false;
    }
  }

  Future<void> falar(String texto, {double? velocidade}) async {
    try {
      await _tts.setSpeechRate(velocidade ?? 1.0);
      await _tts.speak(texto);
    } catch (_) {}
  }

  Future<void> parar() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }

  Future<void> abrirAjustesVoz() async {
    // Não há API pública no flutter_tts; o usuário abre os ajustes do
    // sistema pelo botão na tela de Ajustes (intent de configurações).
  }
}
