class SavedCategory {
  final String key;
  final String label;

  const SavedCategory(this.key, this.label);

  static const List<SavedCategory> allCategories = [
    SavedCategory('all', 'All'),
    SavedCategory('product', 'Products'),
    SavedCategory('comparison', 'Comparisons'),
    SavedCategory('article', 'Articles'),
    SavedCategory('meal', 'Meals'),
  ];

  static String labelFor(String key) {
    for (final cat in allCategories) {
      if (cat.key == key) return cat.label;
    }
    return 'All';
  }
}


class SavedItem {
  final int? id;
  final String itemType;
  final String title;
  final String type;
  final String metadata;
  final DateTime? createdAt;
  final String? openUrl;
  final String? removeUrl;

  const SavedItem({
    required this.id,
    required this.itemType,
    required this.title,
    required this.type,
    required this.metadata,
    required this.createdAt,
    required this.openUrl,
    required this.removeUrl,
  });

  String get subtitle =>
      metadata.isNotEmpty ? '$type · $metadata' : type;

  factory SavedItem.fromJson(Map<String, dynamic> json) {
    final rawType = (json['type'] ?? '').toString();
    final rawItemType = (json['item_type'] ?? rawType.toLowerCase()).toString();
    final createdRaw = json['created_at']?.toString();

    return SavedItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse((json['id'] ?? '').toString()),
      itemType: rawItemType,
      title: (json['title'] ?? 'Saved item').toString(),
      type: rawType,
      metadata: (json['metadata'] ?? '').toString(),
      createdAt: createdRaw != null ? DateTime.tryParse(createdRaw) : null,
      openUrl: json['open_url']?.toString(),
      removeUrl: json['remove_url']?.toString(),
    );
  }
}
