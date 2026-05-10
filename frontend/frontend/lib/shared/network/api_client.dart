import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiClient {
  ApiClient({
    required this.httpClient,
    required this.baseUrl,
  });

  final http.Client httpClient;
  final String baseUrl;

  Uri _uri(String path) {
    final String normalizedBase = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final String normalizedPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$normalizedBase$normalizedPath');
  }

  Future<dynamic> getJson(String path) async {
    final http.Response res = await httpClient.get(
      _uri(path),
      headers: const <String, String>{
        'Accept': 'application/json',
      },
    );
    return _handle(res);
  }

  Future<dynamic> postJson(String path, Map<String, dynamic> body) async {
    final http.Response res = await httpClient.post(
      _uri(path),
      headers: const <String, String>{
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    return _handle(res);
  }

  dynamic _handle(http.Response res) {
    final String raw = res.body;
    dynamic decoded;
    if (raw.isNotEmpty) {
      try {
        decoded = jsonDecode(raw);
      } catch (_) {
        decoded = raw;
      }
    }

    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }

    throw ApiException(
      statusCode: res.statusCode,
      message: _extractMessage(decoded) ?? 'Request failed.',
      body: decoded,
    );
  }

  String? _extractMessage(dynamic decoded) {
    if (decoded is Map<String, dynamic>) {
      final dynamic detail = decoded['detail'];
      if (detail is String) return detail;
      if (detail is Map<String, dynamic>) {
        final dynamic message = detail['message'];
        if (message is String) return message;
      }
      final dynamic message = decoded['message'];
      if (message is String) return message;
    }
    return null;
  }
}

class ApiException implements Exception {
  ApiException({
    required this.statusCode,
    required this.message,
    this.body,
  });

  final int statusCode;
  final String message;
  final dynamic body;

  @override
  String toString() => message;
}
