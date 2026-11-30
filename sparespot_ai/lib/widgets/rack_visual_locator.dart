import 'package:flutter/material.dart';
import '../models/spare_part.dart';
import '../services/inventory_service.dart';

/// Realistic industrial steel shelving & 3D plastic parts-bin locator.
/// Highlights the exact shelf and target bin, and lets staff tap any bin
/// on the rack to inspect what parts are stored inside it.
class RackVisualLocator extends StatelessWidget {
  final SparePart part;

  const RackVisualLocator({
    super.key,
    required this.part,
  });

  @override
  Widget build(BuildContext context) {
    final inventory = InventoryService();
    final rack = inventory.getRack(part.rackId);

    if (rack == null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text('Location: ${part.locationString}'),
      );
    }

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF334155), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Workshop Bay Header Bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFF0B1120),
              borderRadius: BorderRadius.vertical(top: Radius.circular(17)),
              border: Border(
                bottom: BorderSide(color: Color(0xFF334155), width: 1.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.amber.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.amber.withValues(alpha: 0.5)),
                  ),
                  child: const Icon(Icons.warehouse_rounded,
                      color: Colors.amber, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        rack.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${rack.rackId} • ${rack.shelfCount} Steel Tiers • ${rack.boxes.length} Bins',
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 10.5,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF059669), Color(0xFF10B981)],
                    ),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF10B981).withValues(alpha: 0.4),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                  child: Text(
                    'S${part.shelfNumber} • ${part.boxNumber}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Realistic Steel Shelving Frame (Left + Right Slotted Steel Uprights)
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _steelUpright(rack.shelfCount),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      children: List.generate(rack.shelfCount, (shelfIndex) {
                        final currentShelfNum = shelfIndex + 1;
                        final isTargetShelf =
                            currentShelfNum == part.shelfNumber;
                        final shelfBoxes = rack.boxes
                            .where((b) => b.shelfNumber == currentShelfNum)
                            .toList();

                        return Padding(
                          padding: EdgeInsets.only(
                              bottom: shelfIndex < rack.shelfCount - 1 ? 12 : 0),
                          child: _buildShelfTier(
                            context,
                            inventory,
                            rack.rackId,
                            currentShelfNum,
                            isTargetShelf,
                            shelfBoxes,
                          ),
                        );
                      }),
                    ),
                  ),
                  const SizedBox(width: 6),
                  _steelUpright(rack.shelfCount),
                ],
              ),
            ),
          ),

          // Floor Base / Navigation Footnote
          Container(
            margin: const EdgeInsets.fromLTRB(12, 2, 12, 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: const Color(0xFF0B1120).withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Row(
              children: [
                const Icon(Icons.directions_walk_rounded,
                    size: 16, color: Color(0xFF34D399)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Go to ${rack.name} → Tier $part.shelfNumber → Pull ${part.boxNumber} (${part.quantity} in stock). Tap any bin to inspect.',
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 11.5,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Slotted angle-iron upright post with bolt holes
  Widget _steelUpright(int shelfCount) {
    return Container(
      width: 10,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [Color(0xFF475569), Color(0xFF64748B), Color(0xFF334155)],
        ),
        borderRadius: BorderRadius.circular(3),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: List.generate(
          shelfCount * 4,
          (_) => Container(
            width: 4,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFF0F172A),
              borderRadius: BorderRadius.circular(1),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildShelfTier(
    BuildContext context,
    InventoryService inventory,
    String rackId,
    int shelfNum,
    bool isTargetShelf,
    List<dynamic> shelfBoxes,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Shelf bay + bins sitting on the steel shelf beam
        Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
          decoration: BoxDecoration(
            color: isTargetShelf
                ? const Color(0xFF0B1324)
                : const Color(0xFF172033),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
            border: Border.all(
              color: isTargetShelf
                  ? Colors.amber.withValues(alpha: 0.7)
                  : const Color(0xFF334155),
              width: isTargetShelf ? 1.5 : 1,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: isTargetShelf
                          ? Colors.amber.withValues(alpha: 0.2)
                          : const Color(0xFF334155),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'TIER $shelfNum',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                        color: isTargetShelf
                            ? Colors.amberAccent
                            : const Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  if (isTargetShelf) ...[
                    const SizedBox(width: 6),
                    const Text(
                      '• TARGET SHELF',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF34D399),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              if (shelfBoxes.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 10),
                  child: Center(
                    child: Text(
                      'Empty shelf',
                      style: TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ),
                )
              else
                Row(
                  children: shelfBoxes.map((b) {
                    final String boxId = b.boxId as String;
                    final bool isTargetBox = boxId == part.boxNumber;
                    final binParts = inventory
                        .getPartsInBox(boxId)
                        .where((p) => p.rackId == rackId)
                        .toList();
                    return Expanded(
                      child: _buildPlasticBin(
                        context,
                        boxId: boxId,
                        isTargetBox: isTargetBox,
                        itemCount: binParts.length,
                        binParts: binParts,
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
        // Metallic Steel Shelf Beam (3D lip beneath the bins)
        Container(
          height: 7,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isTargetShelf
                  ? [const Color(0xFFF59E0B), const Color(0xFF92400E)]
                  : [const Color(0xFF64748B), const Color(0xFF334155)],
            ),
            borderRadius:
                const BorderRadius.vertical(bottom: Radius.circular(4)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.4),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// 3D-styled workshop parts bin with front handle lip & label card slot
  Widget _buildPlasticBin(
    BuildContext context, {
    required String boxId,
    required bool isTargetBox,
    required int itemCount,
    required List<SparePart> binParts,
  }) {
    return GestureDetector(
      onTap: () => _showBinContents(context, boxId, binParts),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        margin: const EdgeInsets.symmetric(horizontal: 4),
        transform: isTargetBox
            ? Matrix4.translationValues(0, -3, 0)
            : Matrix4.identity(),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isTargetBox
                ? [const Color(0xFF10B981), const Color(0xFF047857)]
                : [const Color(0xFF3B495E), const Color(0xFF283548)],
          ),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isTargetBox
                ? const Color(0xFF6EE7B7)
                : const Color(0xFF475569),
            width: isTargetBox ? 1.8 : 1,
          ),
          boxShadow: isTargetBox
              ? [
                  BoxShadow(
                    color: const Color(0xFF10B981).withValues(alpha: 0.55),
                    blurRadius: 14,
                    spreadRadius: 1,
                  ),
                ]
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Bin open-front rim
            Container(
              height: 5,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.22),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(7)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Column(
                children: [
                  // White/amber physical label card on front of plastic bin
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isTargetBox
                          ? Colors.white
                          : const Color(0xFFE2E8F0).withValues(alpha: 0.9),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      boxId,
                      style: TextStyle(
                        color: isTargetBox
                            ? const Color(0xFF065F46)
                            : const Color(0xFF0F172A),
                        fontSize: isTargetBox ? 11.5 : 10.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (isTargetBox) ...[
                        const Icon(Icons.location_on,
                            size: 13, color: Colors.white),
                        const SizedBox(width: 2),
                        const Text(
                          'HERE',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ] else
                        Text(
                          '$itemCount SKU${itemCount == 1 ? '' : 's'}',
                          style: const TextStyle(
                            color: Color(0xFFCBD5E1),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            // Bin pull-handle slot
            Container(
              width: 26,
              height: 3,
              margin: const EdgeInsets.only(bottom: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBinContents(
      BuildContext context, String boxId, List<SparePart> binParts) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Bin $boxId Contents (${binParts.length})',
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F172A)),
            ),
            const SizedBox(height: 10),
            if (binParts.isEmpty)
              const Text('This bin is currently empty.',
                  style: TextStyle(color: Colors.grey))
            else
              ...binParts.take(6).map(
                    (bp) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        bp.id == part.id
                            ? Icons.location_on
                            : Icons.inventory_2_outlined,
                        color: bp.id == part.id
                            ? const Color(0xFF10B981)
                            : const Color(0xFF475569),
                      ),
                      title: Text(
                        bp.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      subtitle: Text(
                          '${bp.partNumber} • Stock: ${bp.quantity}',
                          style: const TextStyle(fontSize: 11)),
                      trailing: Text('₹${bp.price.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}
