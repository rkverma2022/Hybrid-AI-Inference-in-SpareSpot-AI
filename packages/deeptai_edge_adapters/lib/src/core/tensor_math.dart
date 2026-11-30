import 'dart:math' as math;

/// Fast, lightweight vector and matrix mathematics for on-device ML heads in pure Dart.
class TensorMath {
  static double dot(List<double> a, List<double> b) {
    assert(a.length == b.length, 'Vectors must have identical dimensions');
    double sum = 0.0;
    for (int i = 0; i < a.length; i++) {
      sum += a[i] * b[i];
    }
    return sum;
  }

  static double magnitude(List<double> v) {
    double sum = 0.0;
    for (int i = 0; i < v.length; i++) {
      sum += v[i] * v[i];
    }
    return math.sqrt(sum);
  }

  static List<double> normalize(List<double> v) {
    final mag = magnitude(v);
    if (mag == 0.0) return List<double>.filled(v.length, 0.0);
    return v.map((x) => x / mag).toList();
  }

  static double cosineSimilarity(List<double> a, List<double> b) {
    final magA = magnitude(a);
    final magB = magnitude(b);
    if (magA == 0.0 || magB == 0.0) return 0.0;
    return dot(a, b) / (magA * magB);
  }

  static double euclideanDistance(List<double> a, List<double> b) {
    assert(a.length == b.length);
    double sum = 0.0;
    for (int i = 0; i < a.length; i++) {
      final diff = a[i] - b[i];
      sum += diff * diff;
    }
    return math.sqrt(sum);
  }

  static List<double> softmax(List<double> logits) {
    if (logits.isEmpty) return [];
    double maxLogit = logits.reduce(math.max);
    List<double> expValues = logits.map((l) => math.exp(l - maxLogit)).toList();
    double sumExp = expValues.reduce((a, b) => a + b);
    return expValues.map((e) => e / (sumExp == 0.0 ? 1.0 : sumExp)).toList();
  }

  static List<double> matrixVectorMul(List<List<double>> matrix, List<double> vector) {
    final result = List<double>.filled(matrix.length, 0.0);
    for (int i = 0; i < matrix.length; i++) {
      result[i] = dot(matrix[i], vector);
    }
    return result;
  }
}
