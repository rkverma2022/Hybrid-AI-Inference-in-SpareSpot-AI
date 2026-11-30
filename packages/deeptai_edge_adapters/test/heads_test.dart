import 'package:test/test.dart';
import 'package:deeptai_edge_adapters/deeptai_edge_adapters.dart';

void main() {
  group('DeepTai Edge Adapters Test Suite', () {
    test('TensorMath softmax and cosine similarity', () {
      final v1 = [1.0, 0.0, 0.0];
      final v2 = [1.0, 0.0, 0.0];
      final v3 = [0.0, 1.0, 0.0];

      expect(TensorMath.cosineSimilarity(v1, v2), closeTo(1.0, 0.001));
      expect(TensorMath.cosineSimilarity(v1, v3), closeTo(0.0, 0.001));

      final probs = TensorMath.softmax([2.0, 1.0, 0.1]);
      expect(probs.reduce((a, b) => a + b), closeTo(1.0, 0.001));
      expect(probs[0], greaterThan(probs[1]));
    });

    test('Simulated Gemma Backbone produces normalized embeddings', () async {
      final backbone = DeepTaiSimulatedGemmaBackbone(embeddingDimension: 32);
      final emb = await backbone.embed('Splendor clutch wire');

      expect(emb.length, equals(32));
      expect(TensorMath.magnitude(emb), closeTo(1.0, 0.01));
    });

    test('DeepTai Classifier Head training and prediction', () async {
      final backbone = DeepTaiSimulatedGemmaBackbone(embeddingDimension: 64);
      final classifier = DeepTaiClassifierHead(
        classes: ['Engine', 'Brakes', 'Cables'],
        inputDimension: 64,
      );

      final samples = [
        'piston ring gasket cylinder valve',
        'spark plug ignition engine oil filter',
        'front disc brake pad rear brake shoe',
        'caliper rotor stopper disc brake',
        'clutch cable accelerator wire throttle',
        'speedometer cable clutch wire lever',
      ];
      final labels = [
        'Engine',
        'Engine',
        'Brakes',
        'Brakes',
        'Cables',
        'Cables',
      ];

      final embeddings = <List<double>>[];
      for (final s in samples) {
        embeddings.add(await backbone.embed(s));
      }

      classifier.fit(embeddings: embeddings, labels: labels, epochs: 100, learningRate: 0.15);

      final testEmb = await backbone.embed('front disc brake pad rear brake shoe');
      final pred = classifier.predict(testEmb);
      expect(pred.predictedClass, equals('Brakes'));
      expect(pred.confidence, greaterThan(0.5));
    });

    test('DeepTai Regressor Head predicts price', () async {
      final backbone = DeepTaiSimulatedGemmaBackbone(embeddingDimension: 16);
      final regressor = DeepTaiRegressorHead(inputDimension: 16);

      final samples = ['spark plug basic', 'iridium premium spark plug', 'chain sprocket heavy kit'];
      final prices = [120.0, 650.0, 1200.0];

      final embeddings = <List<double>>[];
      for (final s in samples) {
        embeddings.add(await backbone.embed(s));
      }

      regressor.fit(embeddings: embeddings, targets: prices, epochs: 50);

      final testEmb = await backbone.embed('iridium premium spark plug');
      final predPrice = regressor.predict(testEmb);
      expect(predPrice, greaterThan(300.0));
    });

    test('DeepTai Cluster Head unsupervised clustering', () async {
      final backbone = DeepTaiSimulatedGemmaBackbone(embeddingDimension: 64);
      final cluster = DeepTaiClusterHead(k: 2, inputDimension: 64);

      final samples = [
        'clutch wire cable',
        'accelerator wire cable',
        'wheel bearing 6201',
        'crankshaft bearing 6304',
      ];

      final embeddings = <List<double>>[];
      for (final s in samples) {
        embeddings.add(await backbone.embed(s));
      }

      cluster.fit(embeddings);
      expect(cluster.isTrained, isTrue);

      final test1 = cluster.predict(await backbone.embed('clutch wire cable'));
      final test2 = cluster.predict(await backbone.embed('accelerator wire cable'));
      expect(test1.clusterId, equals(test2.clusterId));

      final testBearing = cluster.predict(await backbone.embed('wheel bearing 6201'));
      expect(testBearing.clusterId, isNot(equals(test1.clusterId)));
    });

    test('DeepTai RLHF Head learns servicing bundle preferences from feedback and persists', () async {
      final backbone = DeepTaiSimulatedGemmaBackbone(embeddingDimension: 64);
      final rlhf = DeepTaiRlhfHead(inputDimension: 64);

      final oilEmb = await backbone.embed('engine oil mobil 10w30');
      final brakeEmb = await backbone.embed('rear brake shoe');
      final plugEmb = await backbone.embed('spark plug');
      final mirrorEmb = await backbone.embed('side mirror');

      rlhf.seedPrior('engine oil', 'spark plug', 0.4);

      // Mechanic repeatedly buys brake shoe with engine oil (+1.0) and rejects mirror (-0.8)
      for (int i = 0; i < 4; i++) {
        rlhf.recordFeedback(
          sourceId: 'P-OIL',
          contextEmbedding: oilEmb,
          targetId: 'P-BRAKE',
          targetEmbedding: brakeEmb,
          reward: 1.0,
        );
        rlhf.recordFeedback(
          sourceId: 'P-OIL',
          contextEmbedding: oilEmb,
          targetId: 'P-MIRROR',
          targetEmbedding: mirrorEmb,
          reward: -0.8,
        );
      }

      expect(rlhf.feedbackCount, equals(8));

      final ranked = rlhf.rankRecommendations(
        sourceId: 'P-OIL',
        sourceTextKey: 'engine oil mobil 10w30',
        contextEmbedding: oilEmb,
        candidateIds: ['P-MIRROR', 'P-PLUG', 'P-BRAKE'],
        candidateTextKeys: ['side mirror', 'spark plug', 'rear brake shoe'],
        candidateEmbeddings: [mirrorEmb, plugEmb, brakeEmb],
        limit: 3,
      );

      expect(ranked.first.itemId, equals('P-BRAKE'));
      expect(ranked.last.itemId, equals('P-MIRROR'));

      // Persistence round-trip
      final saved = rlhf.toJson();
      final restored = DeepTaiRlhfHead(inputDimension: 64)..loadFromJson(saved);
      expect(restored.feedbackCount, equals(8));

      final rankedRestored = restored.rankRecommendations(
        sourceId: 'P-OIL',
        sourceTextKey: 'engine oil mobil 10w30',
        contextEmbedding: oilEmb,
        candidateIds: ['P-MIRROR', 'P-PLUG', 'P-BRAKE'],
        candidateTextKeys: ['side mirror', 'spark plug', 'rear brake shoe'],
        candidateEmbeddings: [mirrorEmb, plugEmb, brakeEmb],
        limit: 3,
      );
      expect(rankedRestored.first.itemId, equals('P-BRAKE'));
    });
  });
}
