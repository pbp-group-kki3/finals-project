/// Search and filter choices sent to `GET /api/products/`.
enum ProductSort {
  relevance('', 'Relevance'),
  grade('grade', 'Best grade');

  const ProductSort(this.apiValue, this.label);
  final String apiValue, label;
}

enum ProcessingFilter {
  any('any', 'Any'),
  notUltra('not_ultra', 'Not ultra-processed');

  const ProcessingFilter(this.apiValue, this.label);
  final String apiValue, label;
}

// Choices shown in the filter screen. The API values are the backend's keys.
const gradeOptions = ['A', 'B', 'C', 'D', 'E'];

const labelOptions = {
  'halal': 'Halal',
  'vegetarian': 'Vegetarian',
  'vegan': 'Vegan',
  'organic': 'Organic',
  'palm_oil_free': 'No palm oil',
};

// The backend only knows these four allergens, so the dialog offers the same.
const allergenOptions = {
  'milk': 'Milk',
  'peanuts': 'Peanuts',
  'gluten': 'Gluten',
  'soy': 'Soy',
};

class ProductFilters {
  const ProductFilters({
    this.grades = const {},
    this.labels = const {},
    this.avoid = const {},
    this.processing = ProcessingFilter.any,
    this.sort = ProductSort.relevance,
  });

  final Set<String> grades;
  final Set<String> labels;
  final Set<String> avoid;
  final ProcessingFilter processing;
  final ProductSort sort;

  /// Number shown in the "Filters (n)" button. Sort is not a filter.
  int get activeCount =>
      grades.length +
      labels.length +
      avoid.length +
      (processing == ProcessingFilter.any ? 0 : 1);

  bool get isDefault => activeCount == 0 && sort == ProductSort.relevance;

  ProductFilters copyWith({
    Set<String>? grades,
    Set<String>? labels,
    Set<String>? avoid,
    ProcessingFilter? processing,
    ProductSort? sort,
  }) => ProductFilters(
    grades: grades ?? this.grades,
    labels: labels ?? this.labels,
    avoid: avoid ?? this.avoid,
    processing: processing ?? this.processing,
    sort: sort ?? this.sort,
  );

  /// Query string pairs; repeated keys are allowed, so a list of pairs is used.
  List<MapEntry<String, String>> toQuery(String query) => [
    if (query.isNotEmpty) MapEntry('q', query),
    for (final grade in grades) MapEntry('grade', grade),
    for (final label in labels) MapEntry('label', label),
    for (final item in avoid) MapEntry('avoid', item),
    if (processing != ProcessingFilter.any)
      MapEntry('processing', processing.apiValue),
    if (sort != ProductSort.relevance) MapEntry('sort', sort.apiValue),
  ];
}
