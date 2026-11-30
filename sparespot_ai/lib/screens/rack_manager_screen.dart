import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../services/inventory_service.dart';
import '../models/rack_location.dart';

class RackManagerScreen extends StatefulWidget {
  const RackManagerScreen({super.key});

  @override
  State<RackManagerScreen> createState() => _RackManagerScreenState();
}

class _RackManagerScreenState extends State<RackManagerScreen> {
  final InventoryService _inventoryService = InventoryService();

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? const Color(0xFFDC2626) : const Color(0xFF059669),
      ),
    );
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
        title: const Text(
          'Shop Racks & QR Codes',
          style: TextStyle(
            color: Color(0xFF0F172A),
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => _showRackFormDialog(),
            icon: const Icon(Icons.add, size: 18),
            label: const Text(
              'Add Rack',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _inventoryService,
        builder: (context, _) {
          final racks = _inventoryService.racks;
          if (racks.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.shelves, size: 52, color: Colors.grey),
                    const SizedBox(height: 12),
                    const Text(
                      'No shop racks configured yet',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ElevatedButton.icon(
                      onPressed: () => _showRackFormDialog(),
                      icon: const Icon(Icons.add),
                      label: const Text('Create First Rack'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: racks.length,
            itemBuilder: (context, index) {
              final rack = racks[index];
              final partsInRack = _inventoryService.getPartsInRack(rack.rackId);

              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: ExpansionTile(
                  initiallyExpanded: index == 0,
                  shape: const Border(),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.shelves, color: Color(0xFF2563EB)),
                  ),
                  title: Text(
                    rack.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  subtitle: Text(
                    '${rack.rackId} • ${rack.shelfCount} shelves • ${rack.boxes.length} boxes • ${partsInRack.length} parts',
                    style: const TextStyle(fontSize: 11.5, color: Colors.grey),
                  ),
                  children: [
                    const Divider(height: 1),
                    // Rack-level CRUD bar
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _showBoxFormDialog(rack),
                            icon: const Icon(Icons.add_box_outlined, size: 16),
                            label: const Text(
                              'Add Box',
                              style: TextStyle(fontSize: 12),
                            ),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(
                              Icons.edit_outlined,
                              size: 20,
                              color: Color(0xFF2563EB),
                            ),
                            tooltip: 'Edit Rack',
                            onPressed: () => _showRackFormDialog(existing: rack),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 20,
                              color: Color(0xFFDC2626),
                            ),
                            tooltip: 'Delete Rack',
                            onPressed: () => _confirmDeleteRack(rack),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    if (rack.boxes.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No boxes in this rack yet. Tap "Add Box" above.',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          children: rack.boxes.map((box) {
                            final boxParts =
                                _inventoryService.getPartsInBox(box.boxId);
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade200),
                              ),
                              child: Row(
                                children: [
                                  GestureDetector(
                                    onTap: () =>
                                        _showPrintQrDialog(context, box, rack),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: Colors.grey.shade300,
                                        ),
                                      ),
                                      child: SizedBox(
                                        width: 46,
                                        height: 46,
                                        child: QrImageView(
                                          data: box.qrCodeData,
                                          version: QrVersions.auto,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              box.boxId,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w900,
                                                fontSize: 13.5,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xFFE2E8F0),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                'Shelf ${box.shelfNumber}',
                                                style: const TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          box.name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade700,
                                          ),
                                        ),
                                        Text(
                                          '${boxParts.length} parts inside',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: Colors.blueAccent,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.qr_code,
                                      size: 20,
                                      color: Color(0xFF0F172A),
                                    ),
                                    tooltip: 'View QR Tag',
                                    onPressed: () =>
                                        _showPrintQrDialog(context, box, rack),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.edit_outlined,
                                      size: 19,
                                      color: Color(0xFF2563EB),
                                    ),
                                    tooltip: 'Edit Box',
                                    onPressed: () =>
                                        _showBoxFormDialog(rack, existing: box),
                                  ),
                                  IconButton(
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 19,
                                      color: Color(0xFFDC2626),
                                    ),
                                    tooltip: 'Delete Box',
                                    onPressed: () =>
                                        _confirmDeleteBox(rack, box),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ─── Add / Edit Rack Dialog ────────────────────────────────────────────────
  void _showRackFormDialog({RackLocation? existing}) {
    final isEdit = existing != null;
    final idCtrl = TextEditingController(
      text: existing?.rackId ?? 'RACK-${String.fromCharCode(65 + _inventoryService.racks.length)}',
    );
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    int shelfCount = existing?.shelfCount ?? 3;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            isEdit ? 'Edit Rack (${existing.rackId})' : 'Add New Rack',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: idCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Rack ID (e.g. RACK-E)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Rack Name (e.g. Rack E - Electrical)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Shelves:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    DropdownButton<int>(
                      value: shelfCount,
                      items: List.generate(8, (i) => i + 1)
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text('$s Shelves'),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => shelfCount = val);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || idCtrl.text.trim().isEmpty) {
                  _showSnack('Rack ID and Name are required.', isError: true);
                  return;
                }
                String? err;
                if (isEdit) {
                  err = await _inventoryService.updateRack(
                    existing.rackId,
                    newRackId: idCtrl.text,
                    name: nameCtrl.text,
                    shelfCount: shelfCount,
                  );
                } else {
                  err = await _inventoryService.addRack(
                    RackLocation(
                      rackId: idCtrl.text.trim().toUpperCase(),
                      name: nameCtrl.text.trim(),
                      shelfCount: shelfCount,
                      boxes: [],
                    ),
                  );
                }
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (err != null) {
                  _showSnack(err, isError: true);
                } else {
                  _showSnack(isEdit
                      ? 'Rack updated & QR codes synced!'
                      : 'Rack added!');
                }
              },
              child: Text(isEdit ? 'Save' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Add / Edit Box Dialog ─────────────────────────────────────────────────
  void _showBoxFormDialog(RackLocation rack, {RackBox? existing}) {
    final isEdit = existing != null;
    final letter = rack.rackId.replaceAll('RACK-', '');
    final nextNum = (rack.boxes.length + 1).toString().padLeft(2, '0');
    final idCtrl = TextEditingController(
      text: existing?.boxId ?? 'BOX-$letter$nextNum',
    );
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    int shelfNum = existing?.shelfNumber ?? 1;
    if (shelfNum > rack.shelfCount) shelfNum = 1;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text(
            isEdit ? 'Edit Box (${existing.boxId})' : 'Add Box to ${rack.rackId}',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: idCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'Box ID (e.g. BOX-A04)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Box Label (e.g. Indicators & Bulbs)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Shelf #:',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    DropdownButton<int>(
                      value: shelfNum,
                      items: List.generate(rack.shelfCount, (i) => i + 1)
                          .map((s) => DropdownMenuItem(
                                value: s,
                                child: Text('Shelf $s'),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) setDialogState(() => shelfNum = val);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty || idCtrl.text.trim().isEmpty) {
                  _showSnack('Box ID and Label are required.', isError: true);
                  return;
                }
                String? err;
                if (isEdit) {
                  err = await _inventoryService.updateBox(
                    rack.rackId,
                    existing.boxId,
                    newBoxId: idCtrl.text,
                    name: nameCtrl.text,
                    shelfNumber: shelfNum,
                  );
                } else {
                  final cleanId = idCtrl.text.trim().toUpperCase();
                  err = await _inventoryService.addBox(
                    rack.rackId,
                    RackBox(
                      boxId: cleanId,
                      name: nameCtrl.text.trim(),
                      shelfNumber: shelfNum,
                      qrCodeData: 'SPAREDOC://${rack.rackId}/$cleanId',
                    ),
                  );
                }
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                if (err != null) {
                  _showSnack(err, isError: true);
                } else {
                  _showSnack(isEdit
                      ? 'Box updated & parts synced!'
                      : 'Box & QR code created!');
                }
              },
              child: Text(isEdit ? 'Save' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  // ─── Delete Rack (with Referential Integrity Reassignment) ─────────────────
  void _confirmDeleteRack(RackLocation rack) {
    final parts = _inventoryService.getPartsInRack(rack.rackId);
    final candidateBoxes = <({RackLocation rack, RackBox box})>[];
    for (final r in _inventoryService.racks) {
      if (r.rackId == rack.rackId) continue;
      for (final b in r.boxes) {
        candidateBoxes.add((rack: r, box: b));
      }
    }

    ({RackLocation rack, RackBox box})? target =
        candidateBoxes.isNotEmpty ? candidateBoxes.first : null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('Delete ${rack.rackId}?'),
          content: parts.isEmpty
              ? Text('Remove "${rack.name}" and its ${rack.boxes.length} empty box(es)?')
              : candidateBoxes.isEmpty
                  ? Text(
                      '${parts.length} part(s) are assigned to ${rack.rackId}, and there are no other racks/boxes to move them to. Create another rack & box first.',
                      style: const TextStyle(color: Color(0xFFDC2626)),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${parts.length} part(s) are currently in ${rack.rackId}. Select a destination box to move them before deleting:',
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: target?.box.boxId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Move parts to',
                            border: OutlineInputBorder(),
                          ),
                          items: candidateBoxes
                              .map((c) => DropdownMenuItem(
                                    value: c.box.boxId,
                                    child: Text(
                                      '${c.rack.rackId} > ${c.box.boxId} (${c.box.name})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (boxId) {
                            if (boxId != null) {
                              setDialogState(() {
                                target = candidateBoxes.firstWhere(
                                  (c) => c.box.boxId == boxId,
                                );
                              });
                            }
                          },
                        ),
                      ],
                    ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            if (parts.isEmpty || candidateBoxes.isNotEmpty)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final err = await _inventoryService.deleteRack(
                    rack.rackId,
                    reassignToRackId: target?.rack.rackId,
                    reassignToBoxId: target?.box.boxId,
                    reassignToShelf: target?.box.shelfNumber,
                  );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  if (err != null) {
                    _showSnack(err, isError: true);
                  } else {
                    _showSnack(parts.isNotEmpty
                        ? 'Moved ${parts.length} parts & deleted ${rack.rackId}.'
                        : 'Deleted ${rack.rackId}.');
                  }
                },
                child: Text(parts.isNotEmpty ? 'Move & Delete' : 'Delete'),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Delete Box (with Referential Integrity Reassignment) ──────────────────
  void _confirmDeleteBox(RackLocation rack, RackBox box) {
    final parts = _inventoryService.getPartsInBox(box.boxId);
    final candidateBoxes = <({RackLocation rack, RackBox box})>[];
    for (final r in _inventoryService.racks) {
      for (final b in r.boxes) {
        if (b.boxId != box.boxId) {
          candidateBoxes.add((rack: r, box: b));
        }
      }
    }

    ({RackLocation rack, RackBox box})? target =
        candidateBoxes.isNotEmpty ? candidateBoxes.first : null;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          title: Text('Delete ${box.boxId}?'),
          content: parts.isEmpty
              ? Text('Remove empty box "${box.name}" from ${rack.rackId}?')
              : candidateBoxes.isEmpty
                  ? Text(
                      '${parts.length} part(s) are inside ${box.boxId}, and there are no other boxes to move them to. Add another box first.',
                      style: const TextStyle(color: Color(0xFFDC2626)),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${parts.length} part(s) are in ${box.boxId}. Choose a destination box to move them:',
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: target?.box.boxId,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Move parts to',
                            border: OutlineInputBorder(),
                          ),
                          items: candidateBoxes
                              .map((c) => DropdownMenuItem(
                                    value: c.box.boxId,
                                    child: Text(
                                      '${c.rack.rackId} > ${c.box.boxId} (${c.box.name})',
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ))
                              .toList(),
                          onChanged: (boxId) {
                            if (boxId != null) {
                              setDialogState(() {
                                target = candidateBoxes.firstWhere(
                                  (c) => c.box.boxId == boxId,
                                );
                              });
                            }
                          },
                        ),
                      ],
                    ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            if (parts.isEmpty || candidateBoxes.isNotEmpty)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFDC2626),
                  foregroundColor: Colors.white,
                ),
                onPressed: () async {
                  final err = await _inventoryService.deleteBox(
                    rack.rackId,
                    box.boxId,
                    reassignToRackId: target?.rack.rackId,
                    reassignToBoxId: target?.box.boxId,
                    reassignToShelf: target?.box.shelfNumber,
                  );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  if (err != null) {
                    _showSnack(err, isError: true);
                  } else {
                    _showSnack(parts.isNotEmpty
                        ? 'Moved ${parts.length} parts & deleted ${box.boxId}.'
                        : 'Deleted ${box.boxId}.');
                  }
                },
                child: Text(parts.isNotEmpty ? 'Move & Delete' : 'Delete'),
              ),
          ],
        ),
      ),
    );
  }

  void _showPrintQrDialog(BuildContext context, RackBox box, RackLocation rack) {
    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            '${box.boxId} QR Sticker',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade300, width: 2),
                ),
                child: Column(
                  children: [
                    Text(
                      rack.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: 180,
                      height: 180,
                      child: QrImageView(
                        data: box.qrCodeData,
                        version: QrVersions.auto,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${box.boxId} (Shelf ${box.shelfNumber})',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      box.name,
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Print and stick this QR sticker onto the shelf box bin for fast camera lookup.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
          ],
        );
      },
    );
  }
}
