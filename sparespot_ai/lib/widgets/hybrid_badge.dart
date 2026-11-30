import 'package:flutter/material.dart';
import '../models/hybrid_inference_result.dart';
import '../services/app_localizations.dart';
import '../services/hybrid_ai_service.dart';
import '../screens/deeptai_studio_screen.dart';

class HybridBadge extends StatelessWidget {
  final InferenceSource source;
  final int latencyMs;
  final double? confidence;
  final bool compact;
  final VoidCallback? onTap;

  const HybridBadge({
    super.key,
    required this.source,
    required this.latencyMs,
    this.confidence,
    this.compact = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isOnDevice = source == InferenceSource.onDeviceNano;
    final primaryColor =
        isOnDevice ? const Color(0xFF10B981) : const Color(0xFF3B82F6);
    final bgColor =
        isOnDevice ? const Color(0xFFE6FBF2) : const Color(0xFFEFF6FF);

    final int? confPct =
        confidence != null ? (confidence! * 100).round().clamp(0, 100) : null;
    final bool isLowConf = confPct != null && confPct < 68;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap ?? () => _showDeepTaiKnowMoreSheet(context, isOnDevice, confPct),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 12,
            vertical: compact ? 4 : 6,
          ),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: primaryColor.withValues(alpha: 0.4),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isOnDevice ? Icons.bolt : Icons.cloud,
                size: compact ? 14 : 16,
                color: primaryColor,
              ),
              const SizedBox(width: 5),
              Text(
                isOnDevice ? L10n.t('on_device_nano') : L10n.t('cloud_flash'),
                style: TextStyle(
                  fontSize: compact ? 11 : 12,
                  fontWeight: FontWeight.w700,
                  color: primaryColor,
                ),
              ),
              const SizedBox(width: 6),
              // Latency Chip
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${latencyMs}ms',
                  style: TextStyle(
                    fontSize: compact ? 9 : 10,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
              if (confPct != null) ...[
                const SizedBox(width: 6),
                // Confidence Chip
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                  decoration: BoxDecoration(
                    color: isLowConf
                        ? const Color(0xFFEF4444)
                        : const Color(0xFF0F172A),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isLowConf ? Icons.warning_amber : Icons.verified,
                        size: compact ? 9 : 11,
                        color: isLowConf ? Colors.white : Colors.amber,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '$confPct%',
                        style: TextStyle(
                          fontSize: compact ? 9 : 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                Icons.info_outline,
                size: compact ? 11 : 13,
                color: primaryColor.withValues(alpha: 0.8),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showDeepTaiKnowMoreSheet(
    BuildContext context,
    bool isOnDevice,
    int? confPct,
  ) {
    final ai = HybridAIService();
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isOnDevice ? Icons.bolt : Icons.cloud,
                  color: isOnDevice
                      ? const Color(0xFF10B981)
                      : const Color(0xFF3B82F6),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isOnDevice
                        ? 'DeepTai On-Device Hybrid Inference'
                        : 'Firebase Cloud Gemini Flash Escalation',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              isOnDevice
                  ? 'Executed 100% locally in ${latencyMs}ms using DeepTai Edge Adapters (64-dim backbone + SGD Classifier + K-Means Clusterer + RLHF Bandit). Zero network tokens used.'
                  : 'Escalated to Cloud Gemini Flash in ${latencyMs}ms for deeper semantic reasoning or vision analysis, combined with DeepTai on-device embeddings & guardrails.',
              style: const TextStyle(
                fontSize: 13,
                color: Color(0xFF334155),
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                _pill('Indexed Parts: ${ai.indexedPartCount}'),
                _pill('RLHF Feedbacks: ${ai.rlhfFeedbackCount}'),
                if (confPct != null) _pill('Confidence: $confPct%'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F172A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const Icon(Icons.hub, size: 18),
                label: Text(L10n.t('open_studio')),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const DeepTaiStudioScreen(),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String text) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      );
}
