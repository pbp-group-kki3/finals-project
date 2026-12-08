int? readInt(Object? value) {
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value);
  }
  return null;
}

double? readDouble(Object? value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    return double.tryParse(value);
  }
  return null;
}

String readString(Object? value) {
  if (value == null) {
    return '';
  }
  return value is String ? value : value.toString();
}

String? readOptionalString(Object? value) {
  final text = readString(value).trim();
  return text.isEmpty ? null : text;
}

bool readBool(Object? value) => value == true;

List<String> readStrings(Object? value) {
  if (value is! List) {
    return const [];
  }
  return [for (final item in value) readString(item)];
}

DateTime? readDate(Object? value) {
  if (value is! String) {
    return null;
  }
  final parsed = DateTime.tryParse(value);
  if (parsed == null) {
    return null;
  }
  return DateTime(parsed.year, parsed.month, parsed.day);
}

Map<String, dynamic> readMap(Object? value) {
  if (value is Map<String, dynamic>) {
    return value;
  }
  if (value is Map) {
    return value.map((key, item) => MapEntry(key.toString(), item));
  }
  return const {};
}

List<Map<String, dynamic>> readMaps(Object? value) {
  if (value is! List) {
    return const [];
  }
  return [for (final item in value) readMap(item)];
}
