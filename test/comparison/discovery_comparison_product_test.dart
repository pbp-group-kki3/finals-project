import 'fixture_repository.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spoonfed_mobile/features/comparison/controllers/comparison_controller.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_fixtures.dart';
import 'package:spoonfed_mobile/features/comparison/services/discovery_comparison_product.dart';
import 'package:spoonfed_mobile/features/main/models/product.dart';

void main() {
  test(
    'Discovery identity survives conversion, selection and a saved snapshot',
    () async {
      final controller = ComparisonController(
        FixtureRepository(),
        sessionIdentity: () => 'test-user',
      );
      addTearDown(controller.dispose);
      final milk = Product.fromJson({
        'barcode': '00123',
        'name': fixtureProducts.first.name,
        'brand': 'Ultra',
        'quantity': '1 L',
        'grade': 'C',
        'image_url': 'https://example.invalid/milk.jpg',
      });
      final item = DiscoveryComparisonProduct.fromProduct(milk)!;
      expect(item.id, '00123');
      expect(item.name, milk.displayName);
      expect(item.columnLabel, 'Ultra, 1 L');
      expect(item.grade, 'C');
      expect((item.image! as NetworkImage).url, milk.imageUrl);
      expect(item.source, same(milk));
      expect(controller.add(item), SelectionResult.added);
      expect(
        controller.add(
          DiscoveryComparisonProduct.fromProduct(milk.copyWith())!,
        ),
        SelectionResult.alreadySelected,
      );
      final other = DiscoveryComparisonProduct.fromProduct(
        Product.fromJson({'barcode': '123'}),
      )!;
      expect(other.image, isNull);
      expect(other.grade, isNull);
      expect(other.name, 'Unnamed product');
      expect(controller.add(other), SelectionResult.added);
      final id = (await controller.save('Milk', ''))!;
      controller.clear();
      expect(controller.record(id)!.products.map((p) => p.id), [
        '00123',
        '123',
      ]);
      expect(
        fixtureSections
            .expand((s) => s.metrics)
            .every((m) => !m.values.containsKey(item.id)),
        isTrue,
      );
    },
  );

  test('a missing barcode cannot create a shared selection identity', () {
    expect(
      DiscoveryComparisonProduct.fromProduct(
        Product.fromJson({'name': 'Milk'}),
      ),
      isNull,
    );
  });
}
