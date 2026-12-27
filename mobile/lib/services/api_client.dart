import "dart:convert";

import "package:http/http.dart" as http;

import "../config/api_config.dart";
import "../models/app_user.dart";
import "../models/book.dart";
import "../models/loan.dart";

typedef BooksFetcher = Future<List<Book>> Function(String search);

class ApiClient {
  ApiClient({http.Client? client, String? baseUrl})
    : _client = client ?? http.Client(),
      _baseUrl = normalizeApiBaseUrl(baseUrl ?? resolvedApiBaseUrl);

  final http.Client _client;
  final String _baseUrl;

  /// Every request is bounded so an unreachable backend surfaces as an
  /// error state instead of spinning forever (e.g. the emulator loopback
  /// default used on a physical device). 30s matches the Vercel function
  /// limit and leaves room for a cold start, which can exceed 15s.
  static const _requestTimeout = Duration(seconds: 30);

  Future<http.Response> _get(Uri url, {Map<String, String>? headers}) {
    return _client.get(url, headers: headers).timeout(_requestTimeout);
  }

  Future<http.Response> _post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return _client
        .post(url, headers: headers, body: body)
        .timeout(_requestTimeout);
  }

  Future<String> register(String name, String email, String password) async {
    final session = await registerSession(name, email, password);
    return session.token;
  }

  Future<String> login(String email, String password) async {
    final session = await loginSession(email, password);
    return session.token;
  }

  Future<AuthSession> registerSession(
    String name,
    String email,
    String password,
  ) {
    return _authSession("/api/auth/register", {
      "name": name,
      "email": email,
      "password": password,
    });
  }

  Future<AuthSession> loginSession(String email, String password) {
    return _authSession("/api/auth/login", {
      "email": email,
      "password": password,
    });
  }

  Future<AppUser> fetchMe(String token) async {
    final response = await _get(
      Uri.parse("$_baseUrl/api/auth/me"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Sesi tidak valid (${response.statusCode})",
      );
    }
    return AppUser.fromJson(Map<String, dynamic>.from(decoded["user"] as Map));
  }

  Future<AppUser> uploadAvatar(String token, String avatarDataUrl) async {
    final response = await _client
        .put(
          Uri.parse("$_baseUrl/api/auth/avatar"),
          headers: {
            "Content-Type": "application/json",
            "Authorization": "Bearer $token",
          },
          body: jsonEncode({"avatar": avatarDataUrl}),
        )
        .timeout(_requestTimeout);
    return _decodeUserResponse(response, "Foto profil gagal disimpan");
  }

  Future<AppUser> deleteAvatar(String token) async {
    final response = await _client
        .delete(
          Uri.parse("$_baseUrl/api/auth/avatar"),
          headers: {"Authorization": "Bearer $token"},
        )
        .timeout(_requestTimeout);
    return _decodeUserResponse(response, "Foto profil gagal dihapus");
  }

  AppUser _decodeUserResponse(http.Response response, String fallbackMessage) {
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "$fallbackMessage (${response.statusCode})",
      );
    }
    return AppUser.fromJson(Map<String, dynamic>.from(decoded["user"] as Map));
  }

  Future<AuthSession> _authSession(
    String path,
    Map<String, String> body,
  ) async {
    final response = await _post(
      Uri.parse("$_baseUrl$path"),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Autentikasi gagal (${response.statusCode})",
      );
    }
    final token = decoded["token"]?.toString();
    if (token == null || token.isEmpty) {
      throw ApiException("Token tidak diterima dari server.");
    }
    final rawUser = decoded["user"] as Map?;
    final user = rawUser == null
        ? AppUser(id: "", name: "", email: "", role: "STUDENT")
        : AppUser.fromJson(Map<String, dynamic>.from(rawUser));
    return AuthSession(token: token, user: user);
  }

  Future<Loan> borrowBook(String token, String bookId) async {
    final response = await _post(
      Uri.parse("$_baseUrl/api/loans"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"bookId": bookId}),
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ?? "Pinjam gagal (${response.statusCode})",
      );
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<Loan> returnLoan(String token, String loanId) async {
    final response = await _post(
      Uri.parse("$_baseUrl/api/loans/$loanId/return"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Pengembalian gagal (${response.statusCode})",
      );
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<List<Loan>> fetchMyLoans(String token) async {
    final response = await _get(
      Uri.parse("$_baseUrl/api/loans/me"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Gagal memuat pinjaman (${response.statusCode})",
      );
    }
    final rawLoans = decoded["loans"] as List<dynamic>? ?? const [];
    return rawLoans
        .map((item) => Loan.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<Loan>> fetchAdminLoans(String token, String status) async {
    final uri = Uri.parse(
      "$_baseUrl/api/admin/loans",
    ).replace(queryParameters: {"status": status});
    final response = await _get(
      uri,
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Gagal memuat pinjaman (${response.statusCode})",
      );
    }
    final rawLoans = decoded["loans"] as List<dynamic>? ?? const [];
    return rawLoans
        .map((item) => Loan.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Book> createAdminBook(
    String token, {
    required String title,
    required String author,
    required String genre,
    required int copiesTotal,
  }) async {
    final response = await _post(
      Uri.parse("$_baseUrl/api/admin/books"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "title": title,
        "author": author,
        "genre": genre,
        "copiesTotal": copiesTotal,
      }),
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Tambah buku gagal (${response.statusCode})",
      );
    }
    return Book.fromJson(Map<String, dynamic>.from(decoded["book"] as Map));
  }

  Future<Loan> forceReturnLoan(String token, String loanId) async {
    final response = await _post(
      Uri.parse("$_baseUrl/api/admin/loans/$loanId/return"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Pengembalian gagal (${response.statusCode})",
      );
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<List<Book>> fetchBooks(String search) async {
    final trimmed = search.trim();
    final uri = Uri.parse(
      "$_baseUrl/api/books",
    ).replace(queryParameters: trimmed.isEmpty ? null : {"q": trimmed});
    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw ApiException("GET /api/books failed: ${response.statusCode}");
    }
    final decoded =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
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
