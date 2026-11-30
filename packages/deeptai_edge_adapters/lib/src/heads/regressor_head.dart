import '../core/tensor_math.dart';

/// Pluggable on-device regression head (predicting price, remaining wear, or days until stockout).
///
/// **Status: REAL.**
/// Implements linear regression trained on-device with L2 (Ridge) regularization.
class DeepTaiRegressorHead {
  final int inputDimension;
  late List<double> weights;
  double bias = 0.0;

  DeepTaiRegressorHead({required this.inputDimension}) {
    weights = List.filled(inputDimension, 0.0);
  }

  double predict(List<double> embedding) {
    assert(embedding.length == inputDimension);
    return TensorMath.dot(weights, embedding) + bias;
  }

  /// Train linear regression weights on-device with L2 regularization (Ridge).
  void fit({
    required List<List<double>> embeddings,
    required List<double> targets,
    int epochs = 30,
    double learningRate = 0.02,
    double l2Penalty = 0.001,
  }) {
    assert(embeddings.length == targets.length);
    for (int epoch = 0; epoch < epochs; epoch++) {
      for (int i = 0; i < embeddings.length; i++) {
        final emb = embeddings[i];
        final target = targets[i];
        final pred = predict(emb);
        final error = pred - target;

        for (int d = 0; d < inputDimension; d++) {
          weights[d] -= learningRate * (error * emb[d] + l2Penalty * weights[d]);
        }
        bias -= learningRate * error;
      }
    }
  }
}
