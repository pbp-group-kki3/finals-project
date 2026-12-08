/// Model for community comments on a Meal of the Day.
class MealComment {
  final int id;
  final String username;
  final String text;
  final DateTime? createdAt;
  final bool isOwner;

  MealComment({
    required this.id,
    required this.username,
    required this.text,
    this.createdAt,
    this.isOwner = false,
  });

  factory MealComment.fromJson(Map<String, dynamic> json) {
    DateTime? parsedDate;
    if (json['created_at'] != null) {
      parsedDate = DateTime.tryParse(json['created_at'].toString());
    }
    return MealComment(
      id: json['id'] as int? ?? 0,
      username: (json['username'] as String?)?.trim().isNotEmpty == true
          ? json['username'] as String
          : 'Anonymous',
      text: json['text'] as String? ?? '',
      createdAt: parsedDate,
      isOwner: json['is_owner'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'text': text,
      'created_at': createdAt?.toIso8601String(),
      'is_owner': isOwner,
    };
  }
}
