import "dart:convert";

import "package:http/http.dart" as http;

import "../models/book.dart";
import "../models/loan.dart";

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

  Future<String> register(String name, String email, String password) {
    return _auth("/api/auth/register", {
      "name": name,
      "email": email,
      "password": password,
    });
  }

  Future<String> login(String email, String password) {
    return _auth("/api/auth/login", {"email": email, "password": password});
  }

  Future<String> _auth(String path, Map<String, String> body) async {
    final response = await _client.post(
      Uri.parse("$_baseUrl$path"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(decoded["error"]?.toString() ?? "Autentikasi gagal (${response.statusCode})");
    }
    final token = decoded["token"]?.toString();
    if (token == null || token.isEmpty) {
      throw ApiException("Token tidak diterima dari server.");
    }
    return token;
  }

  Future<Loan> borrowBook(String token, String bookId) async {
    final response = await _client.post(
      Uri.parse("$_baseUrl/api/loans"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"bookId": bookId}),
    );
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(decoded["error"]?.toString() ?? "Pinjam gagal (${response.statusCode})");
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<Loan> returnLoan(String token, String loanId) async {
    final response = await _client.post(
      Uri.parse("$_baseUrl/api/loans/$loanId/return"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(decoded["error"]?.toString() ?? "Pengembalian gagal (${response.statusCode})");
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<List<Loan>> fetchMyLoans(String token) async {
    final response = await _client.get(
      Uri.parse("$_baseUrl/api/loans/me"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw ApiException(decoded["error"]?.toString() ?? "Gagal memuat pinjaman (${response.statusCode})");
    }
    final rawLoans = decoded["loans"] as List<dynamic>? ?? const [];
    return rawLoans
        .map((item) => Loan.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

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
