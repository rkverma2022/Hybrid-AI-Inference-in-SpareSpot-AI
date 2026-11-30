import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../models/hybrid_inference_result.dart';
import '../models/spare_part.dart';
import '../services/app_localizations.dart';
import '../services/hybrid_ai_service.dart';
import '../services/inventory_service.dart';
import '../widgets/hybrid_badge.dart';

class AddEditPartScreen extends StatefulWidget {
  final SparePart? existingPart;

  const AddEditPartScreen({super.key, this.existingPart});

  @override
  State<AddEditPartScreen> createState() => _AddEditPartScreenState();
}

class _AddEditPartScreenState extends State<AddEditPartScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  late TextEditingController _nameCtrl;
  late TextEditingController _partNumberCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _qtyCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _vehiclesCtrl;
  late TextEditingController _trainingLabelCtrl;

  String _selectedCategory = 'Engine';
  String _selectedRackId = 'RACK-A';
  int _selectedShelf = 1;
  String _selectedBox = 'BOX-A01';

  // Attached photos for display + DeepTai visual training
  final List<({String path, Uint8List bytes})> _attachedPhotos = [];
  bool _isAutoFilling = false;
  int _elapsedMs = 0;
  Timer? _liveTimer;
  PartFormAutoFillResult? _lastAutoFill;

  final List<String> _categories = [
    'Engine',
    'Brakes',
    'Transmission',
    'Cables',
    'Electrical',
    'Bearings',
    'Suspension',
    'Fasteners',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.existingPart;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _partNumberCtrl = TextEditingController(text: p?.partNumber ?? '');
    _priceCtrl = TextEditingController(
        text: p != null ? p.price.toStringAsFixed(0) : '');
    _qtyCtrl =
        TextEditingController(text: p != null ? p.quantity.toString() : '10');
    _descCtrl = TextEditingController(text: p?.description ?? '');
    _vehiclesCtrl = TextEditingController(
        text: p != null ? p.compatibleVehicles.join(', ') : '');
    _trainingLabelCtrl = TextEditingController(text: p?.name ?? '');

    if (p != null) {
      _selectedCategory =
          _categories.contains(p.category) ? p.category : _categories.first;
      _selectedRackId = p.rackId;
      _selectedShelf = p.shelfNumber;
      _selectedBox = p.boxNumber;
      if (p.imagePath != null && File(p.imagePath!).existsSync()) {
        final bytes = File(p.imagePath!).readAsBytesSync();
        _attachedPhotos.add((path: p.imagePath!, bytes: bytes));
      }
    }
  }

  @override
  void dispose() {
    _liveTimer?.cancel();
    _nameCtrl.dispose();
    _partNumberCtrl.dispose();
    _priceCtrl.dispose();
    _qtyCtrl.dispose();
    _descCtrl.dispose();
    _vehiclesCtrl.dispose();
    _trainingLabelCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 85,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() {
      _attachedPhotos.add((path: picked.path, bytes: bytes));
      if (_trainingLabelCtrl.text.trim().isEmpty &&
          _nameCtrl.text.trim().isNotEmpty) {
        _trainingLabelCtrl.text = _nameCtrl.text.trim();
      }
    });
  }

  Future<void> _runHybridAutoFill() async {
    if (_isAutoFilling) return;
    final hint = _nameCtrl.text.trim();
    final photoBytes =
        _attachedPhotos.isNotEmpty ? _attachedPhotos.first.bytes : null;

    if (hint.isEmpty && photoBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Type a part name or attach a photo first so Hybrid AI can auto-fill!'),
        ),
      );
      return;
    }

    setState(() {
      _isAutoFilling = true;
      _elapsedMs = 0;
    });

    final sw = Stopwatch()..start();
    _liveTimer?.cancel();
    _liveTimer = Timer.periodic(const Duration(milliseconds: 30), (_) {
      if (mounted) setState(() => _elapsedMs = sw.elapsedMilliseconds);
    });

    try {
      final result = await HybridAIService().autoFillPartForm(
        partNameHint: hint,
        imageBytes: photoBytes,
      );

      _liveTimer?.cancel();
      sw.stop();

      if (!mounted) return;
      setState(() {
        _isAutoFilling = false;
        _lastAutoFill = result;
        _nameCtrl.text = result.name;
        _partNumberCtrl.text = result.partNumber;
        _selectedCategory = _categories.contains(result.category)
            ? result.category
            : _categories.first;
        _priceCtrl.text = result.price.toStringAsFixed(0);
        _descCtrl.text = result.description;
        _vehiclesCtrl.text = result.compatibleVehicles.join(', ');
        _selectedRackId = result.rackId;
        _selectedShelf = result.shelfNumber;
        _selectedBox = result.boxNumber;
        _trainingLabelCtrl.text = result.visualLabel;
      });
    } catch (e) {
      _liveTimer?.cancel();
      sw.stop();
      if (!mounted) return;
      setState(() => _isAutoFilling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: const Color(0xFFDC2626),
        ),
      );
    }
  }

  Future<void> _savePart() async {
    if (!_formKey.currentState!.validate()) return;

    final vehicles = _vehiclesCtrl.text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    final partId = widget.existingPart?.id ?? const Uuid().v4();
    final primaryImagePath =
        _attachedPhotos.isNotEmpty ? _attachedPhotos.first.path : widget.existingPart?.imagePath;

    final newPart = SparePart(
      id: partId,
      name: _nameCtrl.text.trim(),
      partNumber: _partNumberCtrl.text.trim(),
      category: _selectedCategory,
      compatibleVehicles: vehicles.isNotEmpty ? vehicles : ['Universal'],
      rackId: _selectedRackId,
      shelfNumber: _selectedShelf,
      boxNumber: _selectedBox,
      quantity: int.tryParse(_qtyCtrl.text.trim()) ?? 1,
      price: double.tryParse(_priceCtrl.text.trim()) ?? 0.0,
      description: _descCtrl.text.trim(),
      imagePath: primaryImagePath,
      keywords: _nameCtrl.text.toLowerCase().split(' ') +
          vehicles.map((v) => v.toLowerCase()).toList(),
    );

    if (widget.existingPart != null) {
      await InventoryService().updatePart(newPart);
    } else {
      await InventoryService().addPart(newPart);
    }

    // Train DeepTai Visual Dataset with every attached & labeled photo
    final label = _trainingLabelCtrl.text.trim().isNotEmpty
        ? _trainingLabelCtrl.text.trim()
        : newPart.name;
    int trainedSamples = 0;
    for (final photo in _attachedPhotos) {
      await HybridAIService().saveVisualSample(
        imageFile: File(photo.path),
        partId: newPart.id,
        label: label,
      );
      trainedSamples++;
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          trainedSamples > 0
              ? 'Saved "${newPart.name}" & trained $trainedSamples visual sample(s)!'
              : 'Saved "${newPart.name}" into ${newPart.boxNumber}',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final racks = InventoryService().racks;
    final currentRack = racks.firstWhere(
      (r) => r.rackId == _selectedRackId,
      orElse: () => racks.first,
    );
    final ai = HybridAIService();
    final bool willUseCloud = !ai.simulateOffline &&
        ai.mode != HybridInferenceMode.onlyOnDevice;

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
          widget.existingPart != null
              ? L10n.t('edit_part')
              : L10n.t('add_new_part'),
          style: const TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (widget.existingPart == null)
            TextButton.icon(
              onPressed: _showBulkJsonImportSheet,
              icon: const Icon(Icons.data_object, size: 18, color: Color(0xFF0F172A)),
              label: const Text(
                'Bulk JSON',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                  fontSize: 12.5,
                ),
              ),
            ),
          TextButton.icon(
            onPressed: _savePart,
            icon: const Icon(Icons.check, color: Color(0xFF2563EB)),
            label: Text(
              L10n.t('save'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF2563EB),
              ),
            ),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // 🤖 TOP HYBRID INFERENCE MODEL BANNER (Always shows model in action)
            _buildTopModelBanner(willUseCloud),
            const SizedBox(height: 14),

            // 📷 PART PHOTOS & TRAINING LABELS CARD
            _buildPhotoTrainingSection(),
            const SizedBox(height: 14),

            // Basic Details
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        L10n.t('item_info'),
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      TextButton.icon(
                        onPressed: _isAutoFilling ? null : _runHybridAutoFill,
                        icon: const Icon(Icons.auto_awesome,
                            size: 16, color: Color(0xFF2563EB)),
                        label: const Text(
                          'AI Auto-Fill',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF2563EB),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Part Name *',
                      hintText: 'e.g. Front Disc Brake Pad Set',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        v == null || v.isEmpty ? 'Please enter part name' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _partNumberCtrl,
                    decoration: const InputDecoration(
                      labelText: 'SKU / OEM Part Number *',
                      hintText: 'e.g. BYBRE-DP-01',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) => v == null || v.isEmpty
                        ? 'Please enter part number'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('cat_$_selectedCategory'),
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(
                      labelText: 'Category',
                      border: OutlineInputBorder(),
                    ),
                    items: _categories
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedCategory = v!),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Price (₹) *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Enter price' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _qtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Initial Qty *',
                            border: OutlineInputBorder(),
                          ),
                          validator: (v) =>
                              v == null || v.isEmpty ? 'Enter qty' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _vehiclesCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Compatible Bikes (comma separated)',
                      hintText: 'e.g. Hero Splendor, Passion Pro, HF Deluxe',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _descCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Description / Notes',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Location Assignment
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
                      Icon(Icons.location_on,
                          color: Color(0xFFEF4444), size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Rack & Box Placement',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: ValueKey('rack_$_selectedRackId'),
                    initialValue: _selectedRackId,
                    decoration: const InputDecoration(
                        labelText: 'Target Rack', border: OutlineInputBorder()),
                    items: racks
                        .map((r) => DropdownMenuItem(
                            value: r.rackId, child: Text(r.name)))
                        .toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedRackId = v!;
                        final newRack =
                            racks.firstWhere((r) => r.rackId == v);
                        _selectedBox = newRack.boxes.first.boxId;
                        _selectedShelf = newRack.boxes.first.shelfNumber;
                      });
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    key: ValueKey('box_$_selectedBox'),
                    initialValue: _selectedBox,
                    decoration: const InputDecoration(
                        labelText: 'Target Box', border: OutlineInputBorder()),
                    items: currentRack.boxes.map((b) {
                      return DropdownMenuItem(
                        value: b.boxId,
                        child: Text(
                            '${b.boxId} (Shelf ${b.shelfNumber}) - ${b.name}'),
                      );
                    }).toList(),
                    onChanged: (v) {
                      setState(() {
                        _selectedBox = v!;
                        final box =
                            currentRack.boxes.firstWhere((b) => b.boxId == v);
                        _selectedShelf = box.shelfNumber;
                      });
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _savePart,
              icon: const Icon(Icons.save),
              label: Text(L10n.t('save_train_btn')),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F172A),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildTopModelBanner(bool willUseCloud) {
    final activeSource = _lastAutoFill?.source ??
        (willUseCloud
            ? InferenceSource.firebaseCloudFlash
            : InferenceSource.onDeviceNano);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: _isAutoFilling
              ? [const Color(0xFF1E3A8A), const Color(0xFF2563EB)]
              : [const Color(0xFF0F172A), const Color(0xFF1E293B)],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.hub, color: Color(0xFF34D399), size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  L10n.t('model_in_action'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (_isAutoFilling)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.amber,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${willUseCloud ? "Cloud Flash" : "On-Device Nano"} • ${_elapsedMs}ms',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              else
                HybridBadge(
                  source: activeSource,
                  latencyMs: _lastAutoFill?.latencyMs ?? 0,
                  confidence: _lastAutoFill?.confidence,
                  compact: true,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _lastAutoFill != null
                ? _lastAutoFill!.modelNote
                : (willUseCloud
                    ? 'Ready: Cloud Gemini 1.5 Flash (Multimodal) + On-Device DeepTai fallback. Snap a photo or type a name & tap AI Auto-Fill.'
                    : 'Ready: On-Device DeepTai Nano (Backbone + Regressor + Nearest-Neighbor Rack Mapper). Tap AI Auto-Fill to populate form offline.'),
            style: const TextStyle(
              color: Color(0xFFCBD5E1),
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isAutoFilling ? null : _runHybridAutoFill,
              icon: const Icon(Icons.auto_awesome, size: 17),
              label: Text(
                _isAutoFilling
                    ? 'Running Hybrid Inference...'
                    : L10n.t('auto_fill_btn'),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoTrainingSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.photo_library_outlined,
                  size: 18, color: Color(0xFF2563EB)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  L10n.t('photos_training'),
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ),
              Text(
                '${_attachedPhotos.length} pic(s)',
                style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Colors.grey),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
            'Photos added here are labeled and saved into DeepTai\'s on-device visual dataset on Save.',
            style: TextStyle(fontSize: 11, color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.camera),
                  icon: const Icon(Icons.camera_alt, size: 17),
                  label: Text(L10n.t('camera')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _pickPhoto(ImageSource.gallery),
                  icon: const Icon(Icons.photo, size: 17),
                  label: Text(L10n.t('gallery')),
                ),
              ),
            ],
          ),
          if (_attachedPhotos.isNotEmpty) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _attachedPhotos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  return Stack(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.memory(
                          _attachedPhotos[idx].bytes,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                        ),
                      ),
                      Positioned(
                        top: 2,
                        right: 2,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _attachedPhotos.removeAt(idx)),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.close,
                                size: 14, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _trainingLabelCtrl,
            decoration: const InputDecoration(
              labelText: 'Visual Training Label (for DeepTai Image Search)',
              hintText: 'e.g. Hero Splendor Foam Air Filter',
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.label_outline),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showBulkJsonImportSheet() async {
    final jsonCtrl = TextEditingController();
    bool replaceExisting = false;
    bool importing = false;
    String? statusMsg;
    bool isError = false;

    const sampleJson = '''[
  {
    "name": "Bajaj Pulsar 150 Clutch Cable",
    "partNumber": "BAJ-CAB-150",
    "category": "Cables",
    "compatibleVehicles": ["Bajaj Pulsar 150", "Bajaj Pulsar 180"],
    "rackId": "RACK-C",
    "shelfNumber": 1,
    "boxNumber": "BOX-C01",
    "quantity": 18,
    "price": 145,
    "description": "PTFE-lined stainless steel clutch cable with OEM adjusters."
  },
  {
    "name": "Hero Splendor Rear Brake Shoe",
    "partNumber": "HERO-BRK-100",
    "category": "Brakes",
    "compatibleVehicles": ["Hero Splendor Plus", "Hero HF Deluxe"],
    "rackId": "RACK-B",
    "shelfNumber": 1,
    "boxNumber": "BOX-B02",
    "quantity": 24,
    "price": 175,
    "description": "Asbestos-free aluminum rear drum brake shoe set."
  }
]''';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 18,
                right: 18,
                top: 16,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 18,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.storage_rounded,
                            color: Color(0xFF2563EB)),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Bulk Import Parts (JSON → Local SQLite DB)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(sheetCtx).pop(),
                        ),
                      ],
                    ),
                    Text(
                      'Paste a JSON array `[...]` or `{"parts": [...]}`. All imported parts are persisted to the local SQLite database and indexed by DeepTai.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () {
                            setSheetState(() {
                              jsonCtrl.text = sampleJson;
                              statusMsg = null;
                            });
                          },
                          icon: const Icon(Icons.auto_fix_high, size: 15),
                          label: const Text('Load Sample JSON',
                              style: TextStyle(fontSize: 12)),
                        ),
                        OutlinedButton.icon(
                          onPressed: () {
                            setSheetState(() {
                              jsonCtrl.text =
                                  InventoryService().exportPartsToJson();
                              statusMsg =
                                  'Loaded ${InventoryService().parts.length} parts from local DB.';
                              isError = false;
                            });
                          },
                          icon: const Icon(Icons.download_outlined, size: 15),
                          label: const Text('Export Current DB',
                              style: TextStyle(fontSize: 12)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: jsonCtrl,
                      maxLines: 9,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11.5,
                      ),
                      decoration: InputDecoration(
                        hintText: '[{"name": "...", "category": "Brakes", "price": 250, ...}]',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFC),
                      ),
                    ),
                    const SizedBox(height: 6),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      value: replaceExisting,
                      onChanged: (v) =>
                          setSheetState(() => replaceExisting = v ?? false),
                      title: const Text(
                        'Replace existing inventory (unchecked = append/upsert)',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                    if (statusMsg != null) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: isError
                              ? Colors.red.shade50
                              : Colors.green.shade50,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isError
                                ? Colors.red.shade200
                                : Colors.green.shade200,
                          ),
                        ),
                        child: Text(
                          statusMsg!,
                          style: TextStyle(
                            fontSize: 12,
                            color: isError
                                ? Colors.red.shade800
                                : Colors.green.shade800,
                          ),
                        ),
                      ),
                    ],
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: importing
                            ? null
                            : () async {
                                final messenger = ScaffoldMessenger.of(context);
                                final rootNav = Navigator.of(context);
                                setSheetState(() {
                                  importing = true;
                                  statusMsg = null;
                                });
                                final res = await InventoryService()
                                    .importPartsFromJson(
                                  jsonCtrl.text,
                                  replaceExisting: replaceExisting,
                                );
                                if (!ctx.mounted) return;
                                if (res.importedCount > 0) {
                                  FocusScope.of(ctx).unfocus();
                                  Navigator.of(sheetCtx).pop();
                                  if (mounted) {
                                    rootNav.pop();
                                  }
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Bulk imported ${res.importedCount} part(s) into local SQLite DB!',
                                      ),
                                    ),
                                  );
                                } else {
                                  setSheetState(() {
                                    importing = false;
                                    isError = true;
                                    statusMsg = res.errors.join('\n');
                                  });
                                }
                              },
                        icon: importing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.upload_rounded),
                        label: Text(
                          importing ? 'Importing...' : 'Import to Local DB',
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    Future.delayed(const Duration(milliseconds: 500), jsonCtrl.dispose);
  }
}
