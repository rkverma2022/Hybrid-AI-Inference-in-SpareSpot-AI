import 'dart:io';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:deeptai_edge_adapters/deeptai_edge_adapters.dart';
import '../models/spare_part.dart';
import '../services/app_localizations.dart';
import '../services/hybrid_ai_service.dart';
import '../services/inventory_service.dart';
import '../widgets/rack_visual_locator.dart';

class PartDetailScreen extends StatefulWidget {
  final SparePart part;
  final double? matchConfidence;
  final String? matchReason;

  const PartDetailScreen({
    super.key,
    required this.part,
    this.matchConfidence,
    this.matchReason,
  });

  @override
  State<PartDetailScreen> createState() => _PartDetailScreenState();
}

class _PartDetailScreenState extends State<PartDetailScreen> {
  late SparePart _part;
  List<SparePart> _clusterSimilar = [];
  List<({SparePart part, RlhfRecommendation rec})> _rlhfServicing = [];
  int? _clusterId;
  bool _loadingAiRecs = true;
  String? _webImageUrl;
  bool _loadingImage = true;

  @override
  void initState() {
    super.initState();
    _part = widget.part;
    _loadAiRecommendations();
    _loadPartImage();
  }

  Future<void> _loadPartImage() async {
    final hasLocal =
        _part.imagePath != null && File(_part.imagePath!).existsSync();
    if (hasLocal) {
      if (mounted) setState(() => _loadingImage = false);
      return;
    }
    final url =
        await HybridAIService().fetchPartImageUrl(_part.name, _part.category);
    if (!mounted) return;
    setState(() {
      _webImageUrl = url;
      _loadingImage = false;
    });
  }

  Future<void> _loadAiRecommendations() async {
    final ai = HybridAIService();
    final clusterAssign = await ai.assignPartCluster(
      '${_part.name} ${_part.category} ${_part.keywords.join(' ')}',
    );
    final similar = await ai.getClusterSimilarParts(_part, limit: 4);
    final servicing = await ai.getRlhfServicingRecommendations(_part, limit: 4);
    if (!mounted) return;
    setState(() {
      _clusterId = clusterAssign.clusterId;
      _clusterSimilar = similar;
      _rlhfServicing = servicing;
      _loadingAiRecs = false;
    });
  }

  Future<void> _sendRlhfFeedback(SparePart target, double reward) async {
    await HybridAIService().recordRlhfFeedback(
      sourcePart: _part,
      targetPart: target,
      reward: reward,
    );
    await _loadAiRecommendations();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          reward > 0
              ? '👍 RLHF learned: "${target.name}" pairs with "${_part.name}"'
              : '👎 RLHF updated: lowered "${target.name}" for this service bundle',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _adjustQuantity(int delta) {
    InventoryService().updateQuantity(_part.id, delta);
    setState(() {
      final newQty = (_part.quantity + delta).clamp(0, 9999);
      _part = _part.copyWith(quantity: newQty);
    });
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
        title: Text(
          L10n.t('part_locator'),
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Part Image Card (Local photo OR Internet Image)
            _buildPartImageBanner(),
            const SizedBox(height: 14),

            // Part Header Card
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                _part.category.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ),
                            if (widget.matchConfidence != null) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF5),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(color: const Color(0xFFA7F3D0)),
                                ),
                                child: Text(
                                  'AI Match: ${(widget.matchConfidence! * 100).round()}%${widget.matchReason != null ? " • ${widget.matchReason}" : ""}',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF065F46),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Text(
                              _part.name,
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'SKU / OEM: ${_part.partNumber}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '₹${_part.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const Text(
                            'retail price',
                            style: TextStyle(fontSize: 11, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _part.description,
                    style: const TextStyle(fontSize: 13, color: Color(0xFF475569)),
                  ),
                  const Divider(height: 28),

                  // Stock counter row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Inventory Stock:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            onPressed: () => _adjustQuantity(-1),
                            icon: const Icon(Icons.remove_circle_outline),
                            color: Colors.red,
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${_part.quantity} units',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: () => _adjustQuantity(1),
                            icon: const Icon(Icons.add_circle_outline),
                            color: Colors.green,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // THE VISUAL RACK LOCATOR
            Text(
              L10n.t('physical_map'),
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 8),
            RackVisualLocator(part: _part),
            const SizedBox(height: 20),

            // Compatible Vehicles
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.two_wheeler, size: 20, color: Color(0xFF0F172A)),
                      SizedBox(width: 8),
                      Text(
                        'Compatible Bike Models',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _part.compatibleVehicles.map((vehicle) {
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Text(
                          vehicle,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF334155),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Box QR Code View
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: QrImageView(
                      data: 'SPAREDOC://${_part.rackId}/${_part.boxNumber}',
                      version: QrVersions.auto,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Box QR Tag: ${_part.boxNumber}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Stick this QR tag on the box plastic bin for 1-second instant scanning.',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // 🧠 DeepTai Clustering & RLHF Servicing Recommendations
            _buildDeepTaiRecommendationsSection(),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _buildPartImageBanner() {
    final localPath = _part.imagePath;
    final hasLocal = localPath != null && File(localPath).existsSync();

    return Container(
      height: 170,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (hasLocal)
            Image.file(File(localPath), fit: BoxFit.cover)
          else if (_loadingImage)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(strokeWidth: 2),
                  SizedBox(height: 8),
                  Text('Fetching part image...',
                      style: TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
            )
          else if (_webImageUrl != null)
            Image.network(
              _webImageUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _imagePlaceholder(),
            )
          else
            _imagePlaceholder(),
          Positioned(
            top: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasLocal
                        ? Icons.photo_camera
                        : (_webImageUrl != null
                            ? Icons.public
                            : Icons.build_circle_outlined),
                    color: Colors.white,
                    size: 12,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    hasLocal
                        ? 'Shop Photo'
                        : (_webImageUrl != null
                            ? 'Web Reference'
                            : 'Offline Preview'),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() => Container(
        color: const Color(0xFFF1F5F9),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.two_wheeler, size: 44, color: Color(0xFF94A3B8)),
            const SizedBox(height: 6),
            Text(
              _part.category,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      );

  Widget _buildDeepTaiRecommendationsSection() {
    if (_loadingAiRecs) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. RLHF Servicing / Companion Parts
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE0E7FF)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.auto_awesome,
                      size: 18, color: Color(0xFF4F46E5)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      L10n.t('rlhf_title'),
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEEF2FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '${HybridAIService().rlhfFeedbackCount} feedbacks',
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF4338CA),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                L10n.t('rlhf_sub'),
                style: const TextStyle(fontSize: 11, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              if (_rlhfServicing.isEmpty)
                const Text(
                  'No companion recommendations yet.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                )
              else
                ..._rlhfServicing.map((item) {
                  final p = item.part;
                  final rec = item.rec;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: InkWell(
                            onTap: () {
                              // Implicit positive reward when mechanic selects recommended part
                              HybridAIService().recordRlhfFeedback(
                                sourcePart: _part,
                                targetPart: p,
                                reward: 0.6,
                              );
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => PartDetailScreen(
                                    part: p,
                                    matchConfidence:
                                        (rec.score.clamp(0.4, 0.99)),
                                    matchReason: rec.reason,
                                  ),
                                ),
                              );
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${p.rackId} • ${p.boxNumber} • ₹${p.price.toStringAsFixed(0)}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                                Text(
                                  rec.reason,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF4F46E5),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.thumb_up_alt_outlined,
                              size: 18, color: Color(0xFF10B981)),
                          tooltip: 'Helpful for servicing',
                          onPressed: () => _sendRlhfFeedback(p, 1.0),
                        ),
                        IconButton(
                          icon: const Icon(Icons.thumb_down_alt_outlined,
                              size: 18, color: Color(0xFFEF4444)),
                          tooltip: 'Not relevant',
                          onPressed: () => _sendRlhfFeedback(p, -0.8),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 2. Cluster-Based Similar Products
        if (_clusterSimilar.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.workspaces_outline,
                        size: 18, color: Color(0xFF059669)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Similar Products (DeepTai Cluster #${_clusterId ?? 0})',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _clusterSimilar.map((p) {
                    return ActionChip(
                      backgroundColor: const Color(0xFFF0FDF4),
                      side: const BorderSide(color: Color(0xFFBBF7D0)),
                      label: Text(
                        '${p.name} (₹${p.price.toStringAsFixed(0)})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF065F46),
                        ),
                      ),
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => PartDetailScreen(part: p),
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
