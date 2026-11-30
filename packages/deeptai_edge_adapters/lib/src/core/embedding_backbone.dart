import 'dart:convert';
import 'tensor_math.dart';

/// Abstract contract for an on-device foundation model embedding backbone (e.g. Gemma, Gemini Nano).
abstract class DeepTaiEmbeddingBackbone {
  int get embeddingDimension;
  Future<List<double>> embed(String text);
}

/// A zero-dependency text feature extractor that projects text into a normalized embedding space.
///
/// **Status: SIMULATED (not real Gemma weights).**
/// Uses deterministic UTF-8 byte + character trigram hashing into [embeddingDimension] floats.
/// Does not capture semantic synonyms unless shared keywords exist.
/// In production on Android 14+, swap this [DeepTaiEmbeddingBackbone] implementation
/// with MediaPipe GenAI / AICore Gemma embeddings.
class DeepTaiSimulatedGemmaBackbone implements DeepTaiEmbeddingBackbone {
  @override
  final int embeddingDimension;

  DeepTaiSimulatedGemmaBackbone({this.embeddingDimension = 64});

  @override
  Future<List<double>> embed(String text) async {
    final clean = text.trim().toLowerCase();
    final vector = List<double>.filled(embeddingDimension, 0.0);

    // Hash tokens and character trigrams into embedding dimensions
    final tokens = clean.split(RegExp(r'\s+'));
    for (int tIdx = 0; tIdx < tokens.length; tIdx++) {
      final token = tokens[tIdx];
      final bytes = utf8.encode(token);
      for (int i = 0; i < bytes.length; i++) {
        final dim = (bytes[i] * 31 + i * 17 + tIdx * 7) % embeddingDimension;
        vector[dim] += 1.0 / (tIdx + 1.0);
      }

      // Trigrams
      if (token.length >= 3) {
        for (int i = 0; i <= token.length - 3; i++) {
          final trigram = token.substring(i, i + 3);
          final h = trigram.hashCode.abs() % embeddingDimension;
          vector[h] += 0.5;
        }
      }
    }

    return TensorMath.normalize(vector);
  }
}
