import 'package:http/http.dart' as http;

/// Result of a [checkBackendHealth] call.
class BackendHealth {
  const BackendHealth({required this.ok, required this.detail});

  final bool ok;
  final String detail;
}

/// Asks Supabase Auth whether it is up, to prove the app can reach the
/// backend with its key. No tables exist yet, so this is the simplest real
/// round trip.
///
/// Never throws: a failure is returned as `ok: false` so start-up carries
/// on and the problem is just logged.
Future<BackendHealth> checkBackendHealth({
  required String supabaseUrl,
  required String publishableKey,
  http.Client? client,
}) async {
  final httpClient = client ?? http.Client();
  try {
    final response = await httpClient.get(
      Uri.parse('$supabaseUrl/auth/v1/health'),
      headers: {'apikey': publishableKey},
    ).timeout(const Duration(seconds: 10));
    return response.statusCode == 200
        ? const BackendHealth(ok: true, detail: 'auth is healthy')
        : BackendHealth(ok: false, detail: 'HTTP ${response.statusCode}');
  } on Exception catch (e) {
    return BackendHealth(ok: false, detail: e.toString());
  } finally {
    if (client == null) httpClient.close();
  }
}
