import 'package:http/browser_client.dart';

/// Lets the browser send the Django session cookie with cross-origin comparison requests.
BrowserClient comparisonClient() => BrowserClient()..withCredentials = true;
