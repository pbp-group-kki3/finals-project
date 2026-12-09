import 'package:flutter/foundation.dart';
import '../services/comparison_api.dart';
import '../services/comparison_models.dart';

enum SelectionResult { added, alreadySelected, limitReached }

/// Tracks the active lineup and the saved comparisons for the current account.
class ComparisonController extends ChangeNotifier {
  ComparisonController(
    this.repository, {
    required Object? Function() sessionIdentity,
  }) : _sessionIdentity = sessionIdentity {
    _owner = _sessionIdentity();
  }
  static const limit = 3;
  final ComparisonRepository repository;
  final Object? Function() _sessionIdentity;
  Object? _owner;
  int sessionVersion = 0;
  int collectionVersion = 0;
  int _selectionVersion = 0;
  bool _disposed = false;
  bool _expired = false;
  ComparisonResult? _lastPreview;
  Future<ComparisonResult>? _pendingPreview;
  final _selected = <ComparisonProduct>[];
  final _saved = <int, SavedComparison>{};
  int? _activeSave;
  List<ComparisonProduct> get selected => List.unmodifiable(_selected);
  List<SavedComparison> get saved => List.unmodifiable(_saved.values);
  SavedComparison? record(int id) => _saved[id];
  bool contains(String id) => _selected.any((p) => p.id == id);
  bool get canCompare => _selected.length >= 2;
  bool get isSaved => _activeSave != null;
  bool get signedIn => _owner != null && !_expired;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  void syncSession() {
    final owner = _sessionIdentity();
    if (_owner == owner) return;
    _owner = owner;
    _expired = false;
    _invalidatePrivateData();
  }

  void _invalidatePrivateData() {
    sessionVersion++;
    collectionVersion++;
    _activeSave = null;
    _saved.clear();
    _changed();
  }

  // A response from a previous login must never populate the new account’s collection.
  Future<T> _private<T>(Future<T> Function() call) async {
    syncSession();
    final version = sessionVersion;
    if (!signedIn) {
      throw const ComparisonFailure(
        'Log in to access saved comparisons.',
        authenticationRequired: true,
      );
    }
    try {
      final result = await call();
      syncSession();
      if (_disposed || version != sessionVersion) {
        throw const ComparisonFailure(
          'Your session changed. Reopen the comparison.',
        );
      }
      return result;
    } on ComparisonFailure catch (e) {
      if (e.authenticationRequired && version == sessionVersion && !_expired) {
        _expired = true;
        _invalidatePrivateData();
      }
      rethrow;
    }
  }

  SelectionResult add(ComparisonProduct product) {
    if (contains(product.id)) return SelectionResult.alreadySelected;
    if (_selected.length >= limit) return SelectionResult.limitReached;
    replaceSelection([..._selected, product]);
    return SelectionResult.added;
  }

  void remove(String id) =>
      replaceSelection(_selected.where((p) => p.id != id));
  void clear() => replaceSelection([]);
  void replaceSelection(Iterable<ComparisonProduct> products) {
    final next = products.toList();
    if (listEquals(
      next.map((p) => p.id).toList(),
      _selected.map((p) => p.id).toList(),
    )) {
      return;
    }
    _selected
      ..clear()
      ..addAll(next);
    _activeSave = null;
    if (next.isEmpty) _lastPreview = null;
    _selectionVersion++;
    _pendingPreview = null;
    _changed();
  }

  Future<ComparisonResult> preview() => _pendingPreview ??= _loadPreview();

  Future<ComparisonResult> _loadPreview() async {
    final version = _selectionVersion;
    try {
      final table = await Future.sync(
        () => repository.preview(_selected.map((p) => p.id).toList()),
      );
      if (version == _selectionVersion) _lastPreview = table;
      return table;
    } finally {
      if (version == _selectionVersion) _pendingPreview = null;
    }
  }

  /// Reuses the last preview when removing a product leaves just one column.
  ComparisonResult get remainingProduct {
    final table = _lastPreview;
    final id = _selected.firstOrNull?.id;
    if (id == null || table == null || !table.products.any((p) => p.id == id)) {
      return ComparisonResult(selected, const [], const []);
    }
    final sections = [
      for (final section in table.sections)
        ComparisonSection(section.title, [
          for (final row in section.metrics)
            ComparisonMetric(row.label, {
              if (row.values.containsKey(id)) id: row.values[id]!,
            }),
        ]),
    ];
    return ComparisonResult(selected, sections, const []);
  }

  Future<List<SavedComparison>> loadCollection() async {
    final version = collectionVersion;
    final records = await _private(repository.list);
    if (version == collectionVersion) {
      _saved
        ..clear()
        ..addEntries(records.map((r) => MapEntry(r.id, r)));
      if (!_saved.containsKey(_activeSave)) _activeSave = null;
    }
    return saved;
  }

  Future<SavedComparisonDetail> loadDetail(int id) async {
    final version = collectionVersion;
    final detail = await _private(() => repository.detail(id));
    if (version == collectionVersion) _saved[id] = detail.record;
    return detail;
  }

  Future<int?> save(String name, String notes) async {
    syncSession();
    if (!canCompare || name.trim().isEmpty) return null;
    if (_activeSave != null) return _activeSave;
    final version = _selectionVersion;
    final ids = _selected.map((p) => p.id).toList();
    final record = await _private(
      () => repository.save(ids, name.trim(), notes.trim()),
    );
    _saved[record.id] = record;
    if (_selectionVersion == version) _activeSave = record.id;
    collectionVersion++;
    _changed();
    return record.id;
  }

  Future<bool> edit(int id, String name, String notes) async {
    if (name.trim().isEmpty) return false;
    final record = await _private(
      () => repository.edit(id, name.trim(), notes.trim()),
    );
    _saved[id] = record;
    collectionVersion++;
    _changed();
    return true;
  }

  Future<void> delete(int id) async {
    await _private(() => repository.delete(id));
    _saved.remove(id);
    if (_activeSave == id) _activeSave = null;
    collectionVersion++;
    _changed();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
