import 'package:flutter_tts/flutter_tts.dart';

/// Suara pemandu bahasa Indonesia memakai TTS bawaan perangkat.
class VoiceGuideService {
  final FlutterTts _tts = FlutterTts();
  bool _ready = false;

  Future<void> _ensureReady() async {
    if (_ready) return;
    try {
      await _tts.setLanguage('id-ID');
      await _tts.setSpeechRate(0.48);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      _ready = true;
    } catch (_) {
      // Sebagian perangkat tidak punya suara id-ID; speak() tetap dicoba
      // dengan suara bawaan dan gelembung teks tetap tampil di layar.
      _ready = true;
    }
  }

  Future<void> speak(String message) async {
    await _ensureReady();
    try {
      await _tts.stop();
      await _tts.speak(message);
    } catch (_) {
      // Abaikan kegagalan TTS: perekaman tidak boleh terganggu.
    }
  }

  Future<void> test() {
    return speak(
      'Halo sayang, suara pemandu Kayuh aktif. Setiap satu kilometer aku akan memberi kabar jarak dan waktumu.',
    );
  }

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {
      // Tidak ada tindakan lanjutan yang diperlukan.
    }
  }
}
