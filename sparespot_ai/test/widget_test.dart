// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sparespot_ai/main.dart';
import 'package:sparespot_ai/services/inventory_service.dart';
import 'package:sparespot_ai/services/hybrid_ai_service.dart';

void main() {
  testWidgets('SpareSpot AI smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await InventoryService().initialize();
    await HybridAIService().initialize();

    await tester.pumpWidget(const SpareSpotApp());
    await tester.pumpAndSettle();

    expect(find.text('SpareSpot AI'), findsOneWidget);
    expect(find.text('Multimodal Spare Part Locator'), findsOneWidget);

    // Verify bulk JSON import persists to InventoryService & syncs with HybridAIService
    final initialCount = InventoryService().parts.length;
    final importRes = await InventoryService().importPartsFromJson('''
      [
        {
          "name": "TVS Apache RTR Brake Pad",
          "category": "Brakes",
          "price": 290,
          "quantity": 12
        }
      ]
    ''');
    expect(importRes.importedCount, 1);
    expect(InventoryService().parts.length, initialCount + 1);
    expect(InventoryService().parts.first.name, 'TVS Apache RTR Brake Pad');

    // Verify smart on-device auto-fill domain mapping
    await HybridAIService().setMode(HybridInferenceMode.onlyOnDevice);
    final fill = await HybridAIService().autoFillPartForm(
      partNameHint: 'pulsar 150 front brake pad',
    );
    expect(fill.category, 'Brakes');
    expect(fill.rackId, 'RACK-B');
    expect(fill.boxNumber, 'BOX-B01');
    expect(fill.price, greaterThanOrEqualTo(220));
  });
}
