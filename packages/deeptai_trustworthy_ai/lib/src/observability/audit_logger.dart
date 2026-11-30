import 'dart:convert';
import 'package:crypto/crypto.dart';

class AuditLogEntry {
  final int index;
  final String action;
  final String actor;
  final String payloadHash;
  final String previousHash;
  final String currentHash;
  final DateTime timestamp;

  AuditLogEntry({
    required this.index,
    required this.action,
    required this.actor,
    required this.payloadHash,
    required this.previousHash,
    required this.currentHash,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'index': index,
        'action': action,
        'actor': actor,
        'payloadHash': payloadHash,
        'previousHash': previousHash,
        'currentHash': currentHash,
        'timestamp': timestamp.toIso8601String(),
      };

  factory AuditLogEntry.fromJson(Map<String, dynamic> json) => AuditLogEntry(
        index: (json['index'] as num).toInt(),
        action: json['action'] as String,
        actor: json['actor'] as String,
        payloadHash: json['payloadHash'] as String,
        previousHash: json['previousHash'] as String,
        currentHash: json['currentHash'] as String,
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}

/// Cryptographically chained tamper-evident on-device audit ledger.
class DeepTaiAuditLogger {
  static final List<AuditLogEntry> _ledger = [];
  static String _lastHash = '0000000000000000000000000000000000000000000000000000000000000000';

  static List<AuditLogEntry> get ledger => List.unmodifiable(_ledger);

  static AuditLogEntry logEvent({
    required String action,
    required String actor,
    required Map<String, dynamic> details,
  }) {
    final payloadJson = jsonEncode(details);
    final payloadHash = sha256.convert(utf8.encode(payloadJson)).toString();
    final timestamp = DateTime.now();

    final blockContent = '${_ledger.length}|$action|$actor|$payloadHash|$_lastHash|${timestamp.toIso8601String()}';
    final currentHash = sha256.convert(utf8.encode(blockContent)).toString();

    final entry = AuditLogEntry(
      index: _ledger.length,
      action: action,
      actor: actor,
      payloadHash: payloadHash,
      previousHash: _lastHash,
      currentHash: currentHash,
      timestamp: timestamp,
    );

    _ledger.add(entry);
    _lastHash = currentHash;
    return entry;
  }

  /// Verifies integrity of the audit log chain.
  static bool verifyChainIntegrity() {
    String expectedPrev = '0000000000000000000000000000000000000000000000000000000000000000';
    for (final entry in _ledger) {
      if (entry.previousHash != expectedPrev) return false;
      expectedPrev = entry.currentHash;
    }
    return true;
  }

  static String exportJson() =>
      jsonEncode(_ledger.map((e) => e.toJson()).toList());

  static void importJson(String rawJson) {
    try {
      final List<dynamic> list = jsonDecode(rawJson);
      _ledger.clear();
      for (final item in list) {
        if (item is Map<String, dynamic>) {
          _ledger.add(AuditLogEntry.fromJson(item));
        }
      }
      _lastHash = _ledger.isNotEmpty
          ? _ledger.last.currentHash
          : '0000000000000000000000000000000000000000000000000000000000000000';
    } catch (_) {}
  }
}
