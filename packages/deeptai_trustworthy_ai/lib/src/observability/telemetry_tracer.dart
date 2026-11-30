import 'dart:convert';

class TelemetryTraceSpan {
  final String traceId;
  final String operationName;
  final String inferenceSource; // 'OnDeviceNano', 'FirebaseCloudFlash'
  final int latencyMs;
  final DateTime timestamp;
  final Map<String, dynamic> metadata;

  TelemetryTraceSpan({
    required this.traceId,
    required this.operationName,
    required this.inferenceSource,
    required this.latencyMs,
    required this.timestamp,
    this.metadata = const {},
  });

  Map<String, dynamic> toJson() => {
        'traceId': traceId,
        'operationName': operationName,
        'inferenceSource': inferenceSource,
        'latencyMs': latencyMs,
        'timestamp': timestamp.toIso8601String(),
        'metadata': metadata,
      };

  factory TelemetryTraceSpan.fromJson(Map<String, dynamic> json) =>
      TelemetryTraceSpan(
        traceId: json['traceId'] as String,
        operationName: json['operationName'] as String,
        inferenceSource: json['inferenceSource'] as String,
        latencyMs: (json['latencyMs'] as num).toInt(),
        timestamp: DateTime.parse(json['timestamp'] as String),
        metadata: (json['metadata'] as Map<String, dynamic>?) ?? const {},
      );
}

/// On-device telemetry tracer tracking latency budgets and model execution telemetry.
class DeepTaiTelemetryTracer {
  static final List<TelemetryTraceSpan> _spans = [];

  static List<TelemetryTraceSpan> get traces => List.unmodifiable(_spans);

  static TelemetryTraceSpan recordSpan({
    required String operationName,
    required String inferenceSource,
    required int latencyMs,
    Map<String, dynamic> metadata = const {},
  }) {
    final span = TelemetryTraceSpan(
      traceId: 'tr-${DateTime.now().millisecondsSinceEpoch}-${_spans.length + 1}',
      operationName: operationName,
      inferenceSource: inferenceSource,
      latencyMs: latencyMs,
      timestamp: DateTime.now(),
      metadata: metadata,
    );
    _spans.add(span);
    if (_spans.length > 500) {
      _spans.removeAt(0); // Bounded memory ring buffer
    }
    return span;
  }

  static double get averageLatencyMs {
    if (_spans.isEmpty) return 0.0;
    final total = _spans.fold(0, (sum, s) => sum + s.latencyMs);
    return total / _spans.length;
  }

  static String exportJson() =>
      jsonEncode(_spans.map((s) => s.toJson()).toList());

  static void importJson(String rawJson) {
    try {
      final List<dynamic> list = jsonDecode(rawJson);
      _spans.clear();
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          _spans.add(TelemetryTraceSpan.fromJson(item));
        }
      }
    } catch (_) {}
  }
}
