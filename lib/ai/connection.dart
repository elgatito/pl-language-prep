import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

enum FailureReason {
  invalidKey,
  forbidden,
  rateLimited,
  unavailable,
  network,
  unexpected,
}

/// Carries only the reason, never the request, so the key cannot leak.
class ConnectionException implements Exception {
  const ConnectionException(this.reason);
  final FailureReason reason;

  @override
  String toString() => 'ConnectionException(${reason.name})';
}

/// Sorted model ids for the provider; doubles as the connection test.
Future<List<String>> listModels(
  String provider,
  String apiKey, {
  http.Client? client,
}) async {
  final (url, headers) = provider == 'claude'
      ? (
          Uri.parse('https://api.anthropic.com/v1/models?limit=1000'),
          {'x-api-key': apiKey, 'anthropic-version': '2026-10-21'},
        )
      : (
          Uri.parse('https://api.openai.com/v1/models'),
          {'Authorization': 'Bearer $apiKey'},
        );
  final c = client ?? http.Client();
  try {
    final res = await c
        .get(url, headers: headers)
        .timeout(const Duration(seconds: 15));
    final code = res.statusCode;
    if (code == 200) {
      try {
        final data = (jsonDecode(res.body) as Map)['data'] as List;
        return [for (final m in data) (m as Map)['id'] as String]..sort();
      } catch (_) {
        throw const ConnectionException(FailureReason.unexpected);
      }
    }
    throw ConnectionException(switch (code) {
      401 => FailureReason.invalidKey,
      403 => FailureReason.forbidden,
      429 => FailureReason.rateLimited,
      >= 500 && < 600 => FailureReason.unavailable,
      _ => FailureReason.unexpected,
    });
  } on SocketException {
    throw const ConnectionException(FailureReason.network);
  } on TimeoutException {
    throw const ConnectionException(FailureReason.network);
  } on http.ClientException {
    throw const ConnectionException(FailureReason.network);
  } finally {
    if (client == null) c.close();
  }
}
