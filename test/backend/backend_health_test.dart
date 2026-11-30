import 'package:career_switch/backend/backend_health.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const url = 'https://abc.supabase.co';
  const key = 'sb_publishable_test';

  test('calls the auth health endpoint with the key', () async {
    late http.Request sent;
    final client = MockClient((request) async {
      sent = request;
      return http.Response('{"name":"GoTrue"}', 200);
    });

    final result = await checkBackendHealth(
      supabaseUrl: url,
      publishableKey: key,
      client: client,
    );

    expect(result.ok, isTrue);
    expect(sent.url.toString(), '$url/auth/v1/health');
    expect(sent.headers['apikey'], key);
  });

  test('reports a non-200 status', () async {
    final client = MockClient((_) async => http.Response('nope', 401));

    final result = await checkBackendHealth(
      supabaseUrl: url,
      publishableKey: key,
      client: client,
    );

    expect(result.ok, isFalse);
    expect(result.detail, contains('401'));
  });

  test('reports a network error instead of throwing', () async {
    final client = MockClient((_) => throw http.ClientException('offline'));

    final result = await checkBackendHealth(
      supabaseUrl: url,
      publishableKey: key,
      client: client,
    );

    expect(result.ok, isFalse);
    expect(result.detail, contains('offline'));
  });
}
