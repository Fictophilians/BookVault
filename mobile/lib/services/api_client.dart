import "dart:convert";

import "package:http/http.dart" as http;

import "../models/book.dart";

typedef BooksFetcher = Future<List<Book>> Function(String search);

/// Default base URL targets the Android emulator's host loopback.
/// Physical devices / production: pass --dart-define=API_BASE_URL=http://192.168.x.x:4000
const _defaultBaseUrl = String.fromEnvironment(
  "API_BASE_URL",
  defaultValue: "http://10.0.2.2:4000",
);

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = baseUrl ?? _defaultBaseUrl;

  final http.Client _client;
  final String _baseUrl;

  Future<List<Book>> fetchBooks(String search) async {
    final trimmed = search.trim();
    final uri = Uri.parse("$_baseUrl/api/books").replace(
      queryParameters: trimmed.isEmpty ? null : {"q": trimmed},
    );
    final response = await _client.get(uri);
    if (response.statusCode != 200) {
      throw ApiException("GET /api/books failed: ${response.statusCode}");
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final rawBooks = decoded["books"] as List<dynamic>? ?? const [];
    return rawBooks
        .map((item) => Book.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}

class ApiException implements Exception {
  ApiException(this.message);
  final String message;

  @override
  String toString() => message;
}
