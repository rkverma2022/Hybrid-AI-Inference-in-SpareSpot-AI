import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:deeptai_edge_adapters/deeptai_edge_adapters.dart';
import 'package:deeptai_trustworthy_ai/deeptai_trustworthy_ai.dart';
import '../services/hybrid_ai_service.dart';
import '../services/inventory_service.dart';

class DeepTaiStudioScreen extends StatefulWidget {
  const DeepTaiStudioScreen({super.key});

  @override
  State<DeepTaiStudioScreen> createState() => _DeepTaiStudioScreenState();
}

class _DeepTaiStudioScreenState extends State<DeepTaiStudioScreen> {
  final HybridAIService _aiService = HybridAIService();
  final InventoryService _inventoryService = InventoryService();
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _phraseCtrl = TextEditingController();
  final TextEditingController _testCtrl = TextEditingController();
  final TextEditingController _visualLabelCtrl = TextEditingController();

  String _selectedIntent = 'Diagnostics';
  ClassifierPrediction? _livePrediction;
  double? _estimatedPrice;
  ClusterAssignment? _clusterAssignment;
  bool _isTraining = false;
  File? _selectedVisualFile;
  String? _selectedVisualPartId;
  bool _isAutoLabeling = false;

  static const List<String> _intents = [
    'AssemblyRebuild',
    'SinglePartLookup',
    'Diagnostics',
    'PriceInquiry',
  ];

  @override
  void dispose() {
    _phraseCtrl.dispose();
    _testCtrl.dispose();
    _visualLabelCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickVisualSample(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return;
    final file = File(picked.path);
    setState(() {
      _selectedVisualFile = file;
      _isAutoLabeling = true;
      _selectedVisualPartId ??= _inventoryService.parts.isNotEmpty
          ? _inventoryService.parts.first.id
          : null;
    });

    final auto = await _aiService.labelImageWithCloud(file);
    if (!mounted) return;
    setState(() {
      _visualLabelCtrl.text = auto.label;
      if (auto.suggestedPartId != null &&
          _inventoryService.parts.any((p) => p.id == auto.suggestedPartId)) {
        _selectedVisualPartId = auto.suggestedPartId;
      }
      _isAutoLabeling = false;
    });
  }

  Future<void> _saveVisualSample() async {
    if (_selectedVisualFile == null ||
        _selectedVisualPartId == null ||
        _visualLabelCtrl.text.trim().isEmpty) {
      return;
    }
    await _aiService.saveVisualSample(
      imageFile: _selectedVisualFile!,
      partId: _selectedVisualPartId!,
      label: _visualLabelCtrl.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _selectedVisualFile = null;
      _visualLabelCtrl.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Visual sample saved! Offline photo search will now match it.'),
        backgroundColor: Color(0xFF059669),
      ),
    );
  }

  Future<void> _handleTeach() async {
    final text = _phraseCtrl.text.trim();
    if (text.isEmpty) return;

    setState(() => _isTraining = true);
    await _aiService.teachIntent(text, _selectedIntent);
    if (!mounted) return;
    setState(() => _isTraining = false);

    _phraseCtrl.clear();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Trained "$text" → $_selectedIntent on-device!'),
        backgroundColor: const Color(0xFF059669),
      ),
    );
  }

  Future<void> _handleTest(String query) async {
    if (query.trim().isEmpty) return;
    final pred = await _aiService.predictIntent(query);
    final price = await _aiService.estimatePartPrice(query);
    final cluster = await _aiService.assignPartCluster(query);
    if (!mounted) return;
    setState(() {
      _livePrediction = pred;
      _estimatedPrice = price;
      _clusterAssignment = cluster;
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
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'DeepTai On-Device AI',
              style: TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 17,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              'Edge Adapters & Trustworthy AI',
              style: TextStyle(color: Colors.grey, fontSize: 11),
            ),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _aiService,
        builder: (context, _) {
          final traceCount = DeepTaiTelemetryTracer.traces.length;
          final avgLatency = DeepTaiTelemetryTracer.averageLatencyMs;
          final auditCount = DeepTaiAuditLogger.ledger.length;
          final chainOk = DeepTaiAuditLogger.verifyChainIntegrity();

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Visual Header Card
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.grey.shade200),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(20),
                        ),
                        child: Image.asset(
                          'assets/images/deeptai_engine.jpg',
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'How DeepTai Powers SpareSpot AI',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Instead of fine-tuning a huge model on your phone, DeepTai keeps a fast Gemma backbone and trains tiny on-device adapter layers in milliseconds.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.grey.shade700,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                _miniStat(
                                  'Indexed Parts',
                                  '${_aiService.indexedPartCount}',
                                  const Color(0xFF2563EB),
                                ),
                                const SizedBox(width: 8),
                                _miniStat(
                                  'Trained Samples',
                                  '${_aiService.trainingSampleCount}',
                                  const Color(0xFF059669),
                                ),
                                const SizedBox(width: 8),
                                _miniStat(
                                  'Audit Logs',
                                  '$auditCount',
                                  const Color(0xFF7C3AED),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 3 Simple Layer Cards
                const Text(
                  'Architecture (Simple View)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                _buildLayerCard(
                  step: '1',
                  color: const Color(0xFF2563EB),
                  title: 'Gemma Embedding Backbone',
                  subtitle: 'deeptai_edge_adapters • 64-dim vector space',
                  description:
                      'Turns every part name, SKU, and customer query into numbers so similar items match even with Hinglish or spelling mistakes.',
                  trailing: TextButton.icon(
                    onPressed: () async {
                      await _aiService.rebuildEmbeddings();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Re-indexed ${_aiService.indexedPartCount} parts!',
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Re-index', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(height: 10),
                _buildLayerCard(
                  step: '2',
                  color: const Color(0xFF059669),
                  title: 'Tiny Adapter Heads (No LLM Fine-Tuning)',
                  subtitle: 'Classifier (Active) • Regressor • Cluster • Default',
                  description:
                      'Classifier routes queries into 4 intents: AssemblyRebuild, SinglePartLookup, Diagnostics, or PriceInquiry.',
                ),
                const SizedBox(height: 10),
                _buildLayerCard(
                  step: '3',
                  color: const Color(0xFF7C3AED),
                  title: 'Trustworthy AI Guardrails',
                  subtitle: 'deeptai_trustworthy_ai • Active on every search',
                  description:
                      'Sanitizes PII, blocks prompt injections, balances price bias, explains top matches (XAI), and logs to a tamper-evident SHA-256 chain.',
                  footer: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _trustChip('PII Redactor', true),
                      _trustChip('Risk Guard', true),
                      _trustChip('Bias Mitigator', true),
                      _trustChip('XAI', true),
                      _trustChip(
                        chainOk ? 'Audit Chain OK' : 'Audit Alert',
                        chainOk,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Simple Teach & Test Card
                const Text(
                  'Quick Teach & Test (On-Device Training)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Teach a new shop phrase in 1 tap:',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _phraseCtrl,
                        decoration: InputDecoration(
                          hintText: 'e.g. brake awaz kar raha hai',
                          hintStyle: const TextStyle(fontSize: 13, color: Colors.grey),
                          filled: true,
                          fillColor: const Color(0xFFF1F5F9),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: _selectedIntent,
                              decoration: InputDecoration(
                                filled: true,
                                fillColor: const Color(0xFFF1F5F9),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                              ),
                              items: _intents
                                  .map(
                                    (intent) => DropdownMenuItem(
                                      value: intent,
                                      child: Text(
                                        intent,
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedIntent = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton.icon(
                            onPressed: _isTraining ? null : _handleTeach,
                            icon: const Icon(Icons.school, size: 16),
                            label: Text(_isTraining ? 'Training...' : 'Train'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F172A),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 14,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 28),
                      const Text(
                        'Test All DeepTai Heads Live (Classifier + Regressor + Cluster):',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _testCtrl,
                              onSubmitted: _handleTest,
                              decoration: InputDecoration(
                                hintText: 'Type any query to classify...',
                                hintStyle: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.grey,
                                ),
                                filled: true,
                                fillColor: const Color(0xFFF1F5F9),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(12),
                                  borderSide: BorderSide.none,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          IconButton.filled(
                            onPressed: () => _handleTest(_testCtrl.text),
                            style: IconButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                            ),
                            icon: const Icon(Icons.play_arrow, color: Colors.white),
                          ),
                        ],
                      ),
                      if (_livePrediction != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEFF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Classifier Intent',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Color(0xFF1E40AF),
                                        ),
                                      ),
                                      Text(
                                        _livePrediction!.predictedClass,
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: Color(0xFF0F172A),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF2563EB),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      '${(_livePrediction!.confidence * 100).toInt()}% conf',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_estimatedPrice != null ||
                                  _clusterAssignment != null) ...[
                                const Divider(height: 16),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    if (_estimatedPrice != null)
                                      Text(
                                        'Regressor Est.: ₹${_estimatedPrice!.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF059669),
                                        ),
                                      ),
                                    if (_clusterAssignment != null)
                                      Text(
                                        'Cluster #${_clusterAssignment!.clusterId + 1} (${(_clusterAssignment!.similarityScore * 100).toInt()}% sim)',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF7C3AED),
                                        ),
                                      ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Visual Dataset & Cloud-Assisted Auto-Labeling
                const Text(
                  'Visual Dataset (Image + Label Training)',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add labeled photos so offline image search can recognize parts. When online with a Gemini key, Cloud auto-labels the photo for you.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _pickVisualSample(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt, size: 16),
                              label: const Text('Snap Photo',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _pickVisualSample(ImageSource.gallery),
                              icon: const Icon(Icons.photo_library, size: 16),
                              label: const Text('Pick Image',
                                  style: TextStyle(fontSize: 12)),
                            ),
                          ),
                        ],
                      ),
                      if (_selectedVisualFile != null) ...[
                        const SizedBox(height: 12),
                        if (_isAutoLabeling)
                          const LinearProgressIndicator(minHeight: 3),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _visualLabelCtrl,
                          decoration: InputDecoration(
                            labelText: 'Visual Label (Cloud-prepared / editable)',
                            filled: true,
                            fillColor: const Color(0xFFF1F5F9),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        DropdownButtonFormField<String>(
                          initialValue: _selectedVisualPartId,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'Assign to Spare Part',
                            filled: true,
                            fillColor: const Color(0xFFF1F5F9),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: _inventoryService.parts
                              .map((p) => DropdownMenuItem(
                                    value: p.id,
                                    child: Text(
                                      '${p.name} (${p.partNumber})',
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedVisualPartId = val),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _saveVisualSample,
                            icon: const Icon(Icons.save, size: 16),
                            label: const Text('Save Visual Sample'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F172A),
                              foregroundColor: Colors.white,
                            ),
                          ),
                        ),
                      ],
                      if (_aiService.visualSamples.isNotEmpty) ...[
                        const Divider(height: 24),
                        Text(
                          'Saved Visual Samples (${_aiService.visualSampleCount})',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 6),
                        ..._aiService.visualSamples.map((s) => ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: const Icon(Icons.image,
                                  color: Color(0xFF2563EB), size: 20),
                              title: Text(s.partName,
                                  style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(s.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 11)),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline,
                                    size: 18, color: Color(0xFFDC2626)),
                                onPressed: () =>
                                    _aiService.deleteVisualSample(s.id),
                              ),
                            )),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Telemetry Summary
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _telemetryItem('Searches Traced', '$traceCount'),
                      _telemetryItem(
                        'Avg Latency',
                        '${avgLatency.toStringAsFixed(0)} ms',
                      ),
                      _telemetryItem('Audit Entries', '$auditCount'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _miniStat(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 10,
                color: Color(0xFF475569),
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLayerCard({
    required String step,
    required Color color,
    required String title,
    required String subtitle,
    required String description,
    Widget? trailing,
    Widget? footer,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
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
              CircleAvatar(
                radius: 14,
                backgroundColor: color,
                child: Text(
                  step,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey.shade700,
              height: 1.35,
            ),
          ),
          if (footer != null) ...[
            const SizedBox(height: 10),
            footer,
          ],
        ],
      ),
    );
  }

  Widget _trustChip(String label, bool active) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: active ? const Color(0xFFECFDF5) : const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: active ? const Color(0xFFA7F3D0) : const Color(0xFFFCA5A5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            active ? Icons.verified : Icons.error_outline,
            size: 12,
            color: active ? const Color(0xFF059669) : const Color(0xFFDC2626),
          ),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: active ? const Color(0xFF065F46) : const Color(0xFF991B1B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _telemetryItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
          ),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10.5, color: Colors.grey),
        ),
      ],
    );
  }
}
