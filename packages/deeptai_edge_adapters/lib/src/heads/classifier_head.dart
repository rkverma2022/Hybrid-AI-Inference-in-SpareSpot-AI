import 'dart:math' as math;
import '../core/tensor_math.dart';

class ClassifierPrediction {
  final String predictedClass;
  final double confidence; // 0.0 to 1.0
  final Map<String, double> classProbabilities;

  ClassifierPrediction({
    required this.predictedClass,
    required this.confidence,
    required this.classProbabilities,
  });

  int get confidencePercentage => (confidence * 100).round().clamp(0, 100);
}

/// Pluggable on-device classification head operating on frozen embeddings.
///
/// **Status: REAL.**
/// Implements a multi-class linear softmax layer trained on-device using
/// Stochastic Gradient Descent (SGD) with cross-entropy loss.
class DeepTaiClassifierHead {
  final List<String> classes;
  final int inputDimension;
  late List<List<double>> weights; // [numClasses x inputDimension]
  late List<double> biases;

  DeepTaiClassifierHead({
    required this.classes,
    required this.inputDimension,
  }) {
    final rand = math.Random(42);
    weights = List.generate(
      classes.length,
      (_) => List.generate(inputDimension, (_) => (rand.nextDouble() - 0.5) * 0.05),
    );
    biases = List.filled(classes.length, 0.0);
  }

  /// Evaluates an embedding vector and returns probabilities and predicted class.
  ClassifierPrediction predict(List<double> embedding) {
    assert(embedding.length == inputDimension);
    final logits = TensorMath.matrixVectorMul(weights, embedding);
    for (int i = 0; i < logits.length; i++) {
      logits[i] += biases[i];
    }
    final probs = TensorMath.softmax(logits);

    int bestIndex = 0;
    double maxProb = probs[0];
    for (int i = 1; i < probs.length; i++) {
      if (probs[i] > maxProb) {
        maxProb = probs[i];
        bestIndex = i;
      }
    }

    final probMap = <String, double>{};
    for (int i = 0; i < classes.length; i++) {
      probMap[classes[i]] = probs[i];
    }

    return ClassifierPrediction(
      predictedClass: classes[bestIndex],
      confidence: maxProb,
      classProbabilities: probMap,
    );
  }

  /// On-device Stochastic Gradient Descent (SGD) training in milliseconds.
  void fit({
    required List<List<double>> embeddings,
    required List<String> labels,
    int epochs = 25,
    double learningRate = 0.05,
  }) {
    assert(embeddings.length == labels.length);
    for (int epoch = 0; epoch < epochs; epoch++) {
      for (int i = 0; i < embeddings.length; i++) {
        final emb = embeddings[i];
        final label = labels[i];
        final targetIdx = classes.indexOf(label);
        if (targetIdx == -1) continue;

        final logits = TensorMath.matrixVectorMul(weights, emb);
        for (int k = 0; k < logits.length; k++) {
          logits[k] += biases[k];
        }
        final probs = TensorMath.softmax(logits);

        // Softmax cross-entropy gradient
        for (int c = 0; c < classes.length; c++) {
          final target = (c == targetIdx) ? 1.0 : 0.0;
          final error = probs[c] - target;

          for (int d = 0; d < inputDimension; d++) {
            weights[c][d] -= learningRate * error * emb[d];
          }
          biases[c] -= learningRate * error;
        }
      }
    }
  }
}
