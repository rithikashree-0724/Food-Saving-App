// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_food_saver/utils/food_safety_engine.dart';

void main() {
  test('food safety engine marks clean refrigerated food as safe', () {
    final result = FoodSafetyEngine.evaluate(
      foodType: 'Veg',
      category: 'Rice',
      cookedTime: DateTime.now().subtract(const Duration(hours: 1)),
      currentTime: DateTime.now(),
      storageType: 'Refrigerated',
      packagingType: 'Sealed',
      reheated: false,
      reheatedCount: 0,
      smellCondition: 'Normal',
      flags: const [],
      qualityScore: 100,
    );

    expect(result.status, 'SAFE');
    expect(result.score, greaterThanOrEqualTo(80));
  });
}
