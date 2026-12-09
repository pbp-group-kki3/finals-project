import 'dart:js_interop';
import 'package:http/browser_client.dart';

@JS('document.cookie')
external String get _cookies;

BrowserClient comparisonClient() => BrowserClient()..withCredentials = true;
String? browserCsrfToken() {
  for (final cookie in _cookies.split(';')) {
    final entry = cookie.trim();
    if (entry.startsWith('csrftoken=')) return entry.substring(10);
  }
  return null;
}
