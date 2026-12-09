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

    final openUrl = json['open_url']?.toString();
    var id = int.tryParse((json['id'] ?? '').toString());
    if (id == null && rawItemType == 'comparison' && openUrl != null) {
      // Older Profile responses identify the snapshot only in its detail link.
      final path = Uri.tryParse(openUrl)?.path ?? '';
      final match = RegExp(r'^/profiles/saved/comparisons/(\d+)/?$').firstMatch(path);
      id = int.tryParse(match?.group(1) ?? '');
    }

    if (id == null && rawItemType == 'article' && openUrl != null) {
      final path = Uri.tryParse(openUrl)?.path ?? '';
      final match = RegExp(r'^/blog/saved/(\d+)/?$').firstMatch(path);
      id = int.tryParse(match?.group(1) ?? '');
    }

    return SavedItem(
      id: id,
      itemType: rawItemType,
      title: (json['title'] ?? 'Saved item').toString(),
      type: rawType,
      metadata: (json['metadata'] ?? '').toString(),
      createdAt: createdRaw != null ? DateTime.tryParse(createdRaw) : null,
      openUrl: openUrl,
      removeUrl: json['remove_url']?.toString(),
    );
  }
}
