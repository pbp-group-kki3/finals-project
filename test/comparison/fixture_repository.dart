import 'package:spoonfed_mobile/features/comparison/services/comparison_api.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_fixtures.dart';
import 'package:spoonfed_mobile/features/comparison/services/comparison_models.dart';

class FixtureRepository implements ComparisonRepository {
  final records = <int, SavedComparison>{};
  int nextId = 1;
  ComparisonProduct product(String id) =>
      fixtureProducts.where((p) => p.id == id).firstOrNull ??
      ComparisonProduct(id, id, id, id);
  @override
  Future<ComparisonResult> preview(List<String> ids) async =>
      ComparisonResult(ids.map(product).toList(), fixtureSections, []);
  @override
  Future<List<SavedComparison>> list() async =>
      records.values.toList().reversed.toList();
  @override
  Future<SavedComparisonDetail> detail(int id) async {
    final r = records[id]!;
    return SavedComparisonDetail(
      r,
      await preview(r.products.map((p) => p.id).toList()),
    );
  }

  @override
  Future<SavedComparison> save(
    List<String> ids,
    String name,
    String notes,
  ) async {
    final id = nextId++;
    return records[id] = SavedComparison(id, name, notes, ids.map(product));
  }

  @override
  Future<SavedComparison> edit(int id, String name, String notes) async =>
      records[id] = SavedComparison(id, name, notes, records[id]!.products);
  @override
  Future<void> delete(int id) async {
    records.remove(id);
  }
}
