class ApiConfig {
  // Set API_BASE_URL to the Django HTTPS origin when building for deployment.
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:8000',
  );
}
