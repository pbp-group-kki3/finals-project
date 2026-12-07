/// Represents a recently viewed product
class HistoryItem {
  final int id;
  final String barcode;
  final String productName;
  final DateTime? viewedAt;

  const HistoryItem({
    required this.id,
    required this.barcode,
    required this.productName,
    required this.viewedAt,
  });

  /// Subtitle displayed under the product name
  String get subtitle {
    if (viewedAt == null) return 'Barcode $barcode';
    final local = viewedAt!.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return 'Barcode $barcode · Viewed $hh:$mm';
  }

  factory HistoryItem.fromJson(Map<String, dynamic> json) {
    final viewedRaw = json['viewed_at']?.toString();
    return HistoryItem(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse((json['id'] ?? '0').toString()) ?? 0,
      barcode: (json['barcode'] ?? '').toString(),
      productName: (json['product_name'] ?? 'Unknown Product').toString(),
      viewedAt: viewedRaw != null ? DateTime.tryParse(viewedRaw) : null,
    );
  }
}
