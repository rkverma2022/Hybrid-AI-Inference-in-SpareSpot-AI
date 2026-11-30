import 'dart:math' as math;
import '../core/tensor_math.dart';

class ClusterAssignment {
  final int clusterId;
  final double distanceToCentroid;
  final double similarityScore;

  ClusterAssignment({
    required this.clusterId,
    required this.distanceToCentroid,
    required this.similarityScore,
  });
}

/// Pluggable on-device unsupervised clustering head (e.g. grouping customer inquiries & unclassified parts).
///
/// **Status: REAL.**
/// Implements K-Means clustering with farthest-seed initialization and L2-normalized centroids.
class DeepTaiClusterHead {
  final int k;
  final int inputDimension;
  late List<List<double>> centroids;
  bool _isTrained = false;

  bool get isTrained => _isTrained;

  DeepTaiClusterHead({
    required this.k,
    required this.inputDimension,
  }) {
    centroids = [];
  }

  /// Trains K-Means centroids directly on on-device embedding representations.
  void fit(List<List<double>> embeddings, {int maxIterations = 15}) {
    if (embeddings.isEmpty) return;

    // Pick distinct seed centroids
    centroids = [];
    if (embeddings.length >= k) {
      centroids.add(List<double>.from(embeddings[0]));
      // Find vector furthest from first centroid
      double maxDist = -1.0;
      int bestSecond = 1;
      for (int i = 1; i < embeddings.length; i++) {
        final dist = TensorMath.euclideanDistance(embeddings[0], embeddings[i]);
        if (dist > maxDist) {
          maxDist = dist;
          bestSecond = i;
        }
      }
      centroids.add(List<double>.from(embeddings[bestSecond]));
      for (int i = 2; i < k; i++) {
        centroids.add(List<double>.from(embeddings[i % embeddings.length]));
      }
    } else {
      for (int i = 0; i < k; i++) {
        centroids.add(List<double>.from(embeddings[i % embeddings.length]));
      }
    }

    for (int iter = 0; iter < maxIterations; iter++) {
      final clusterSums = List.generate(centroids.length, (_) => List.filled(inputDimension, 0.0));
      final clusterCounts = List.filled(centroids.length, 0);

      for (final emb in embeddings) {
        int bestCluster = 0;
        double bestDist = double.infinity;
        for (int c = 0; c < centroids.length; c++) {
          final dist = TensorMath.euclideanDistance(emb, centroids[c]);
          if (dist < bestDist) {
            bestDist = dist;
            bestCluster = c;
          }
        }
        for (int d = 0; d < inputDimension; d++) {
          clusterSums[bestCluster][d] += emb[d];
        }
        clusterCounts[bestCluster]++;
      }

      // Update centroids
      for (int c = 0; c < centroids.length; c++) {
        if (clusterCounts[c] > 0) {
          for (int d = 0; d < inputDimension; d++) {
            centroids[c][d] = clusterSums[c][d] / clusterCounts[c];
          }
          centroids[c] = TensorMath.normalize(centroids[c]);
        }
      }
    }

    _isTrained = true;
  }

  ClusterAssignment predict(List<double> embedding) {
    assert(_isTrained, 'Cluster head must be fit before calling predict()');
    int bestCluster = 0;
    double bestDist = double.infinity;

    for (int c = 0; c < centroids.length; c++) {
      final dist = TensorMath.euclideanDistance(embedding, centroids[c]);
      if (dist < bestDist) {
        bestDist = dist;
        bestCluster = c;
      }
    }

    final sim = TensorMath.cosineSimilarity(embedding, centroids[bestCluster]);
    return ClusterAssignment(
      clusterId: bestCluster,
      distanceToCentroid: bestDist,
      similarityScore: sim,
    );
  }
}
