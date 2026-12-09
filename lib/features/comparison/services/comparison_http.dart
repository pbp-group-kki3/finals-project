import 'package:http/http.dart' as http;

/// Creates the HTTP client used for comparison requests on native platforms.
http.Client comparisonClient() => http.Client();
