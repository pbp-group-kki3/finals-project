import 'package:flutter/foundation.dart';
import '../data/comparison_models.dart';

enum SelectionResult { added, alreadySelected, limitReached }

class ComparisonController extends ChangeNotifier {
  static const limit = 3;
  final _selected = <ComparisonProduct>[];
  final _saved = <int, SavedComparison>{};
  int _nextId = 1;
  int? _activeSave;
  List<ComparisonProduct> get selected => List.unmodifiable(_selected);
  List<SavedComparison> get saved =>
      List.unmodifiable(_saved.values.toList().reversed);
  SavedComparison? record(int id) => _saved[id];
  bool contains(String id) => _selected.any((p) => p.id == id);
  bool get canCompare => _selected.length >= 2;
  bool get isSaved => _activeSave != null;
  SelectionResult add(ComparisonProduct product) {
    if (contains(product.id)) return SelectionResult.alreadySelected;
    if (_selected.length >= limit) return SelectionResult.limitReached;
    _selected.add(product);
    _selectionChanged();
    return SelectionResult.added;
  }

  void remove(String id) {
    if (!contains(id)) return;
    _selected.removeWhere((p) => p.id == id);
    _selectionChanged();
  }

  void clear() {
    if (_selected.isEmpty) return;
    _selected.clear();
    _selectionChanged();
  }

  void _selectionChanged() {
    _activeSave = null;
    notifyListeners();
  }

  int? save(String name, String notes) {
    if (!canCompare || name.trim().isEmpty) return null;
    if (_activeSave != null) return _activeSave;
    final id = _nextId++;
    _saved[id] = SavedComparison(id, name.trim(), notes.trim(), _selected);
    _activeSave = id;
    notifyListeners();
    return id;
  }

  bool edit(int id, String name, String notes) {
    final old = _saved[id];
    if (old == null || name.trim().isEmpty) return false;
    _saved[id] = SavedComparison(id, name.trim(), notes.trim(), old.products);
    notifyListeners();
    return true;
  }

  void delete(int id) {
    if (_saved.remove(id) == null) return;
    if (_activeSave == id) _activeSave = null;
    notifyListeners();
  }
}
