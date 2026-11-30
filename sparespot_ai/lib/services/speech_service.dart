import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

class SpeechService extends ChangeNotifier {
  static final SpeechService _instance = SpeechService._internal();
  factory SpeechService() => _instance;
  SpeechService._internal();

  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isAvailable = false;
  bool _isListening = false;
  String _lastWords = '';

  bool get isAvailable => _isAvailable;
  bool get isListening => _isListening;
  String get lastWords => _lastWords;

  Future<bool> initSpeech() async {
    try {
      _isAvailable = await _speech.initialize(
        onStatus: (status) {
          if (status == 'notListening' || status == 'done') {
            _isListening = false;
            notifyListeners();
          }
        },
        onError: (errorNotification) {
          debugPrint('Speech error: $errorNotification');
          _isListening = false;
          notifyListeners();
        },
      );
    } catch (e) {
      debugPrint('Speech init failed: $e');
      _isAvailable = false;
    }
    notifyListeners();
    return _isAvailable;
  }

  Future<void> startListening({
    required Function(String text) onResult,
  }) async {
    _lastWords = '';
    if (!_isAvailable) {
      await initSpeech();
    }

    if (_isAvailable) {
      _isListening = true;
      notifyListeners();
      try {
        await _speech.listen(
          onResult: (result) {
            _lastWords = result.recognizedWords;
            notifyListeners();
            if (result.finalResult || _lastWords.isNotEmpty) {
              onResult(_lastWords);
            }
          },
          listenOptions: stt.SpeechListenOptions(
            listenFor: const Duration(seconds: 10),
            pauseFor: const Duration(seconds: 3),
            localeId: 'en_IN', // Defaults to Indian English / Hinglish
          ),
        );
      } catch (e) {
        debugPrint('Listen error: $e');
        _isListening = false;
        notifyListeners();
      }
    } else {
      debugPrint('Speech to text not available on this platform/device');
    }
  }

  Future<void> stopListening() async {
    if (_isListening) {
      await _speech.stop();
      _isListening = false;
      notifyListeners();
    }
  }
}
