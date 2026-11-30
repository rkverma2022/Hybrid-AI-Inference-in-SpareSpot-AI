import 'package:flutter/material.dart';
import 'package:deeptai_trustworthy_ai/deeptai_trustworthy_ai.dart';
import '../models/hybrid_inference_result.dart';
import '../services/app_localizations.dart';

/// Full-detail view for DeepTai XAI & Trustworthy AI.
/// Opened when user taps the [DeepTai XAI & Trustworthy AI] card in SearchResultsScreen.
///
/// Shows:
///   • Per-token Feature Attribution bars (real weighted lexical scoring)
///   • Counterfactual note (references actual alternative part)
///   • PII Sanitization result (were any fields redacted?)
///   • Risk Assessment result (safe / flagged, which patterns)
///   • Last 10 Telemetry Spans (real ring-buffer records)
///   • Last 10 Audit Log Entries (real SHA-256 chained ledger)
///   • Chain Integrity status (live verifyChainIntegrity() call)
class DeepTaiTrustDetailScreen extends StatefulWidget {
  final HybridInferenceResult result;
  final String query;

  const DeepTaiTrustDetailScreen({
    super.key,
    required this.result,
    required this.query,
  });

  @override
  State<DeepTaiTrustDetailScreen> createState() =>
      _DeepTaiTrustDetailScreenState();
}

class _DeepTaiTrustDetailScreenState extends State<DeepTaiTrustDetailScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tab;
  late final bool _chainIntegrity;

  static const _primary = Color(0xFF059669);
  static const _bg = Color(0xFFF0FDF4);
  static const _border = Color(0xFFBBF7D0);
  static const _dark = Color(0xFF065F46);

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 4, vsync: this);
    _chainIntegrity = DeepTaiAuditLogger.verifyChainIntegrity();
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF0F172A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: _bg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: _border),
              ),
              child: const Icon(Icons.verified_user, color: _primary, size: 18),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  L10n.t('trust_details'),
                  style: const TextStyle(
                    color: Color(0xFF0F172A),
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'XAI · Governance · Observability',
                  style: TextStyle(color: Colors.grey, fontSize: 11),
                ),
              ],
            ),
          ],
        ),
        bottom: TabBar(
          controller: _tab,
          labelColor: _primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: _primary,
          labelStyle:
              const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          tabs: const [
            Tab(text: 'XAI'),
            Tab(text: 'Guardrails'),
            Tab(text: 'Telemetry'),
            Tab(text: 'Audit Log'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tab,
        children: [
          _buildXaiTab(),
          _buildGuardrailsTab(),
          _buildTelemetryTab(),
          _buildAuditTab(),
        ],
      ),
    );
  }

  // ─── TAB 1: XAI ────────────────────────────────────────────────────────────

  Widget _buildXaiTab() {
    final report = widget.result.explanationReport;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionHeader('Feature Attribution', Icons.bar_chart,
            subtitle: 'Real weighted token overlap — NOT gradient-based SHAP/LIME'),
        const SizedBox(height: 10),

        if (report == null || report.attributions.isEmpty)
          _emptyState('No attribution data', 'Query returned no matches.')
        else ...[
          // Decision Summary
          _infoCard(
            icon: Icons.psychology,
            color: _primary,
            title: 'Decision Summary',
            content: report.decisionSummary,
          ),
          const SizedBox(height: 12),

          // Per-token bars
          _sectionHeader('Token Contributions', Icons.tune),
          const SizedBox(height: 8),
          ...report.attributions.map((a) => _attributionBar(a)),
          const SizedBox(height: 4),
          _methodNote(
            '⚙️ Score formula: 0.35 + (matchCount / queryLen) × 0.50 + positionBonus\n'
            'Positive = token found in matched item name or match reason.\n'
            'Neutral = token not found (contributes indirectly via embedding).',
          ),
          const SizedBox(height: 14),

          // Counterfactual
          _sectionHeader('Counterfactual Note', Icons.swap_horiz),
          const SizedBox(height: 8),
          _infoCard(
            icon: Icons.info_outline,
            color: const Color(0xFF3B82F6),
            title: 'What would change the result?',
            content: report.counterfactualNote,
          ),
        ],

        const SizedBox(height: 20),
        _sectionHeader('What is REAL vs APPROXIMATE', Icons.balance),
        const SizedBox(height: 8),
        _auditStatusRow('Feature Attribution', 'APPROXIMATE',
            'Weighted lexical token overlap — not backprop/SHAP/LIME', isOk: true),
        _auditStatusRow('Counterfactual Note', 'REAL',
            'References the actual alternative part name + match reason', isOk: true),
        _auditStatusRow('Decision Summary', 'REAL',
            'Built from actual matched part name, confidence, and match reason', isOk: true),
      ],
    );
  }

  Widget _attributionBar(FeatureAttribution attr) {
    final isPositive = attr.impactDirection == 'positive';
    final color = isPositive ? _primary : Colors.grey.shade400;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '"${attr.token}"',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: isPositive ? _dark : Colors.grey.shade600,
                ),
              ),
              const Spacer(),
              if (attr.matchCount > 0)
                Text(
                  '${attr.matchCount}× match',
                  style: const TextStyle(fontSize: 10, color: Colors.grey),
                ),
              const SizedBox(width: 8),
              Text(
                '${(attr.importanceScore * 100).toInt()}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: attr.importanceScore,
              minHeight: 6,
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation<Color>(
                isPositive ? _primary.withValues(alpha: 0.7) : Colors.grey.shade300,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── TAB 2: Guardrails ─────────────────────────────────────────────────────

  Widget _buildGuardrailsTab() {
    final pii = widget.result.sanitizationResult;
    final risk = widget.result.riskAssessment;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // PII Sanitizer
        _sectionHeader('PII Sanitizer', Icons.shield,
            subtitle: 'Real regex redaction — genuinely strips phone/plate/email/card'),
        const SizedBox(height: 10),
        if (pii == null)
          _emptyState('No PII data', 'Query did not go through sanitization.')
        else ...[
          _statusBadgeCard(
            label: pii.containsPii ? '⚠️ PII Detected & Redacted' : '✅ No PII Detected',
            sublabel: pii.containsPii
                ? 'Sensitive data was stripped before inference.'
                : 'Input was clean — no phone numbers, plates, emails, or card numbers found.',
            color: pii.containsPii ? Colors.amber : _primary,
          ),
          if (pii.sanitizedText != widget.query.toLowerCase().trim()) ...[
            const SizedBox(height: 10),
            _infoCard(
              icon: Icons.edit_off,
              color: Colors.orange,
              title: 'Sanitized Input Sent to Model',
              content: pii.sanitizedText.isEmpty
                  ? '(empty after redaction)'
                  : pii.sanitizedText,
            ),
          ],
          const SizedBox(height: 4),
          _methodNote(
            'Patterns redacted: phone numbers (IN 10-digit), vehicle reg plates,\n'
            'email addresses, and 16-digit card numbers.',
          ),
        ],

        const SizedBox(height: 20),

        // Risk Detector
        _sectionHeader('Risk Detector', Icons.gpp_bad,
            subtitle: 'Real pattern matching — blocks prompt injection & jailbreaks'),
        const SizedBox(height: 10),
        if (risk == null)
          _emptyState('No risk data', 'Risk assessment not run.')
        else ...[
          _statusBadgeCard(
            label: risk.isSafe ? '✅ Safe — No Adversarial Patterns' : '🚨 BLOCKED — Adversarial Query',
            sublabel: risk.isSafe
                ? risk.recommendations
                : risk.flaggedRisks.join('\n'),
            color: risk.isSafe ? _primary : Colors.red,
          ),
          if (risk.flaggedRisks.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...risk.flaggedRisks.map(
              (r) => _infoCard(
                icon: Icons.warning_amber,
                color: Colors.red,
                title: 'Flagged Pattern',
                content: r,
              ),
            ),
          ],
          const SizedBox(height: 4),
          _methodNote(
            'Checked patterns: "ignore previous instructions", "jailbreak",\n'
            '"system prompt override", "act as an evil ai", "developer mode enable",\n'
            '"sudo rm", "<script>" and others.',
          ),
        ],

        const SizedBox(height: 20),

        // Bias Mitigator note
        _sectionHeader('Bias Mitigator', Icons.balance,
            subtitle: 'Real reranking — reorders by price when scores within 5%'),
        const SizedBox(height: 10),
        _statusBadgeCard(
          label: '✅ Applied to Every Search',
          sublabel:
              'If two parts score within 5% of each other, the lower-priced part ranks higher.\n'
              'This prevents expensive parts from unfairly dominating results.',
          color: _primary,
        ),
        const SizedBox(height: 4),
        _methodNote(
          'Implementation: DeepTaiBiasMitigator.mitigate() in deeptai_trustworthy_ai package.\n'
          'This is a genuine re-ranking logic, not a simulation.',
        ),
      ],
    );
  }

  // ─── TAB 3: Telemetry ──────────────────────────────────────────────────────

  Widget _buildTelemetryTab() {
    final spans = DeepTaiTelemetryTracer.traces.reversed.take(15).toList();
    final avg = DeepTaiTelemetryTracer.averageLatencyMs;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionHeader('Telemetry Spans', Icons.timeline,
            subtitle: 'Real ring-buffer (500 entries max) — persisted across sessions'),
        const SizedBox(height: 10),

        // Stats row
        Row(
          children: [
            Expanded(
              child: _statCard('Total Spans',
                  '${DeepTaiTelemetryTracer.traces.length}', Icons.layers),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard('Avg Latency',
                  '${avg.toStringAsFixed(1)} ms', Icons.speed),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (spans.isEmpty)
          _emptyState('No spans yet', 'Run a search to record telemetry.')
        else
          ...spans.map((s) => _spanCard(s)),
      ],
    );
  }

  Widget _spanCard(TelemetryTraceSpan s) {
    final isCloud = s.inferenceSource.contains('Cloud') ||
        s.inferenceSource.contains('Flash');
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCloud ? Icons.cloud : Icons.memory,
                size: 14,
                color: isCloud ? const Color(0xFF3B82F6) : _primary,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.operationName,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: isCloud
                      ? const Color(0xFFEFF6FF)
                      : _bg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${s.latencyMs} ms',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    color: isCloud ? const Color(0xFF2563EB) : _primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${s.inferenceSource} · ${_fmtTime(s.timestamp)}',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
          Text(
            'ID: ${s.traceId}',
            style: const TextStyle(
                fontSize: 10, color: Colors.grey, fontFamily: 'monospace'),
          ),
          if (s.metadata.isNotEmpty) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: s.metadata.entries.map((e) {
                return Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    '${e.key}: ${e.value}',
                    style: const TextStyle(fontSize: 10, color: Color(0xFF475569)),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ─── TAB 4: Audit Log ──────────────────────────────────────────────────────

  Widget _buildAuditTab() {
    final entries = DeepTaiAuditLogger.ledger.reversed.take(15).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _sectionHeader('Cryptographic Audit Ledger', Icons.lock,
            subtitle: 'Real SHA-256 hash-chained tamper-evident log'),
        const SizedBox(height: 10),

        // Chain integrity status
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _chainIntegrity
                ? const Color(0xFFF0FDF4)
                : const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _chainIntegrity
                  ? const Color(0xFFBBF7D0)
                  : const Color(0xFFFCA5A5),
            ),
          ),
          child: Row(
            children: [
              Icon(
                _chainIntegrity ? Icons.verified : Icons.broken_image,
                color: _chainIntegrity
                    ? _primary
                    : const Color(0xFFDC2626),
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _chainIntegrity
                          ? 'Chain Integrity: VERIFIED ✓'
                          : 'Chain Integrity: COMPROMISED ✗',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: _chainIntegrity
                            ? _dark
                            : const Color(0xFF991B1B),
                      ),
                    ),
                    Text(
                      _chainIntegrity
                          ? 'All ${DeepTaiAuditLogger.ledger.length} entries hash-chained correctly. No tampering detected.'
                          : 'Hash chain broken — log may have been modified.',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Stats row
        Row(
          children: [
            Expanded(
              child: _statCard('Total Entries',
                  '${DeepTaiAuditLogger.ledger.length}', Icons.list_alt),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _statCard('Algorithm', 'SHA-256', Icons.lock_outline),
            ),
          ],
        ),
        const SizedBox(height: 14),

        if (entries.isEmpty)
          _emptyState('No audit entries yet', 'Run a search to generate audit log entries.')
        else
          ...entries.map((e) => _auditEntryCard(e)),

        const SizedBox(height: 8),
        _methodNote(
          'Each entry: SHA-256(index|action|actor|payloadHash|prevHash|timestamp)\n'
          'Chain: each entry\'s hash becomes the next entry\'s previousHash.\n'
          'verifyChainIntegrity() walks the full chain on every screen open.',
        ),
      ],
    );
  }

  Widget _auditEntryCard(AuditLogEntry e) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '#${e.index}',
                  style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF475569)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  e.action,
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
              ),
              Text(
                _fmtTime(e.timestamp),
                style: const TextStyle(fontSize: 10, color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Actor: ${e.actor}',
            style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
          ),
          const SizedBox(height: 6),
          _hashRow('Payload', e.payloadHash),
          _hashRow('Prev', e.previousHash),
          _hashRow('Hash', e.currentHash),
        ],
      ),
    );
  }

  Widget _hashRow(String label, String hash) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 46,
            child: Text(
              '$label:',
              style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey),
            ),
          ),
          Expanded(
            child: Text(
              hash.length > 20 ? '${hash.substring(0, 20)}…' : hash,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF64748B),
                fontFamily: 'monospace',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Shared helpers ────────────────────────────────────────────────────────

  Widget _sectionHeader(String title, IconData icon, {String? subtitle}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: _primary),
              const SizedBox(width: 6),
              Text(title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  )),
            ],
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ],
      );

  Widget _infoCard({
    required IconData icon,
    required Color color,
    required String title,
    required String content,
  }) =>
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Colors.grey)),
                  const SizedBox(height: 4),
                  Text(content,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF0F172A), height: 1.4)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _statusBadgeCard({
    required String label,
    required String sublabel,
    required Color color,
  }) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: color)),
            const SizedBox(height: 4),
            Text(sublabel,
                style: const TextStyle(
                    fontSize: 12, color: Color(0xFF475569), height: 1.4)),
          ],
        ),
      );

  Widget _auditStatusRow(String component, String status, String detail,
      {bool isOk = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(isOk ? Icons.check_circle : Icons.warning_amber,
                size: 16, color: isOk ? _primary : Colors.amber),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(component,
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700)),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: isOk
                              ? const Color(0xFFD1FAE5)
                              : const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(status,
                            style: TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                                color: isOk
                                    ? _primary
                                    : const Color(0xFF92400E))),
                      ),
                    ],
                  ),
                  Text(detail,
                      style: const TextStyle(
                          fontSize: 11, color: Colors.grey, height: 1.3)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _methodNote(String text) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Text(text,
            style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF64748B),
                fontFamily: 'monospace',
                height: 1.5)),
      );

  Widget _statCard(String label, String value, IconData icon) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: _primary),
            const SizedBox(height: 6),
            Text(value,
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF0F172A))),
            Text(label,
                style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      );

  Widget _emptyState(String title, String sub) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          children: [
            Icon(Icons.inbox_outlined, size: 40, color: Colors.grey.shade300),
            const SizedBox(height: 10),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, color: Colors.grey)),
            Text(sub,
                style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      );

  String _fmtTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    final s = t.second.toString().padLeft(2, '0');
    return '$h:$m:$s';
  }
}
