import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  bool available = false;
  bool listening = false;

  Future<bool> initialize() async {
    try {
      available = await _speech.initialize(
        onStatus: (status) => listening = status == 'listening',
        onError: (_) => listening = false,
      );
      await _tts.setSpeechRate(0.45);
      await _tts.setPitch(1.0);
      return available;
    } catch (_) {
      available = false;
      return false;
    }
  }

  Future<void> start({
    required void Function(String text) onResult,
  }) async {
    if (!available) {
      final ok = await initialize();
      if (!ok) return;
    }
    final locales = await _speech.locales();
    final tamil = locales.where(
      (l) => l.localeId.toLowerCase().startsWith('ta'),
    );
    final localeId = tamil.isNotEmpty ? tamil.first.localeId : null;

    await _speech.listen(
      onResult: (result) => onResult(result.recognizedWords),
      localeId: localeId,
      listenFor: const Duration(seconds: 20),
      pauseFor: const Duration(seconds: 3),
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        listenMode: ListenMode.confirmation,
      ),
    );
  }

  Future<void> stop() => _speech.stop();

  Future<void> speak(String text) async {
    if (kIsWeb) {
      try {
        await _tts.setLanguage('ta-IN');
      } catch (_) {}
    } else {
      try {
        await _tts.setLanguage('ta-IN');
      } catch (_) {
        await _tts.setLanguage('en-IN');
      }
    }
    await _tts.speak(text);
  }
}
