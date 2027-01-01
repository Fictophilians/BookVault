import "dart:async";
import "dart:convert";
import "dart:io";

import "package:http/http.dart" as http;

import "../config/api_config.dart";
import "../models/admin_stats.dart";
import "../models/app_user.dart";
import "../models/book.dart";
import "../models/book_filter.dart";
import "../models/loan.dart";

typedef BooksFetcher = Future<List<Book>> Function(String search);
typedef PagedBooksFetcher =
    Future<PagedBooks> Function(String search, int page, int limit);
typedef FilteredBooksFetcher =
    Future<List<Book>> Function(String search, BookFilter filter);
typedef FilteredPagedBooksFetcher =
    Future<PagedBooks> Function(
      String search,
      int page,
      int limit,
      BookFilter filter,
    );
typedef GenresFetcher = Future<List<String>> Function();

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

  Future<http.Response> _send(Future<http.Response> Function() run) async {
    try {
      return await run().timeout(_requestTimeout);
    } on TimeoutException {
      throw ApiException("Koneksi ke server terlalu lama. Coba lagi ya.");
    } on SocketException {
      throw ApiException(
        "Tidak bisa terhubung ke server. Periksa koneksi internet kamu dan coba lagi.",
      );
    } on http.ClientException {
      throw ApiException(
        "Tidak bisa terhubung ke server. Periksa koneksi internet kamu dan coba lagi.",
      );
    }
  }

  Map<String, dynamic> _decodeJson(http.Response response) {
    try {
      return jsonDecode(utf8.decode(response.bodyBytes))
          as Map<String, dynamic>;
    } on FormatException {
      throw ApiException(
        "Respons server tidak valid. Coba lagi ya.",
        statusCode: response.statusCode,
      );
    }
  }

  Future<http.Response> _get(Uri url, {Map<String, String>? headers}) {
    return _send(() => _client.get(url, headers: headers));
  }

  Future<http.Response> _post(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return _send(() => _client.post(url, headers: headers, body: body));
  }

  Future<http.Response> _put(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return _send(() => _client.put(url, headers: headers, body: body));
  }

  Future<http.Response> _delete(Uri url, {Map<String, String>? headers}) {
    return _send(() => _client.delete(url, headers: headers));
  }

  Future<http.Response> _patch(
    Uri url, {
    Map<String, String>? headers,
    Object? body,
  }) {
    return _send(() => _client.patch(url, headers: headers, body: body));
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
    final decoded = _decodeJson(response);
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Sesi tidak valid (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    return AppUser.fromJson(Map<String, dynamic>.from(decoded["user"] as Map));
  }

  Future<AppUser> uploadAvatar(String token, String avatarDataUrl) async {
    final response = await _put(
      Uri.parse("$_baseUrl/api/auth/avatar"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"avatar": avatarDataUrl}),
    );
    return _decodeUserResponse(response, "Foto profil gagal disimpan");
  }

  Future<AppUser> deleteAvatar(String token) async {
    final response = await _delete(
      Uri.parse("$_baseUrl/api/auth/avatar"),
      headers: {"Authorization": "Bearer $token"},
    );
    return _decodeUserResponse(response, "Foto profil gagal dihapus");
  }

  Future<AppUser> updateProfileName(String token, String name) async {
    final response = await _patch(
      Uri.parse("$_baseUrl/api/auth/me"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({"name": name.trim()}),
    );
    return _decodeUserResponse(response, "Nama gagal diperbarui");
  }

  Future<void> changePassword(
    String token, {
    required String currentPassword,
    required String newPassword,
  }) async {
    final response = await _put(
      Uri.parse("$_baseUrl/api/auth/password"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode({
        "currentPassword": currentPassword,
        "newPassword": newPassword,
      }),
    );
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Password gagal diubah (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
  }

  AppUser _decodeUserResponse(http.Response response, String fallbackMessage) {
    final decoded = _decodeJson(response);
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "$fallbackMessage (${response.statusCode})",
        statusCode: response.statusCode,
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
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Autentikasi gagal (${response.statusCode})",
        statusCode: response.statusCode,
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
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ?? "Pinjam gagal (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<Loan> returnLoan(String token, String loanId) async {
    final response = await _post(
      Uri.parse("$_baseUrl/api/loans/$loanId/return"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Pengembalian gagal (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<Loan> renewLoan(String token, String loanId) async {
    final response = await _post(
      Uri.parse("$_baseUrl/api/loans/$loanId/renew"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Perpanjangan gagal (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<List<Loan>> fetchMyLoans(String token) async {
    final response = await _get(
      Uri.parse("$_baseUrl/api/loans/me"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = _decodeJson(response);
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Gagal memuat pinjaman (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    final rawLoans = decoded["loans"] as List<dynamic>? ?? const [];
    return rawLoans
        .map((item) => Loan.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<AdminStats> fetchAdminStats(String token) async {
    final response = await _get(
      Uri.parse("$_baseUrl/api/admin/stats"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = _decodeJson(response);
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Gagal memuat statistik (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    final rawStats = decoded["stats"] as Map? ?? const {};
    return AdminStats.fromJson(Map<String, dynamic>.from(rawStats));
  }

  Future<List<Loan>> fetchAdminLoans(String token, String status) async {
    final uri = Uri.parse(
      "$_baseUrl/api/admin/loans",
    ).replace(queryParameters: {"status": status});
    final response = await _get(
      uri,
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = _decodeJson(response);
    if (response.statusCode != 200) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Gagal memuat pinjaman (${response.statusCode})",
        statusCode: response.statusCode,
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
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Tambah buku gagal (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    return Book.fromJson(Map<String, dynamic>.from(decoded["book"] as Map));
  }

  Future<Book> updateAdminBookCopies(
    String token,
    String bookId,
    int copiesTotal,
  ) {
    return updateAdminBook(token, bookId, copiesTotal: copiesTotal);
  }

  Future<Book> updateAdminBook(
    String token,
    String bookId, {
    String? title,
    String? author,
    String? genre,
    int? copiesTotal,
  }) async {
    final payload = <String, Object>{
      if (title != null) "title": title.trim(),
      if (author != null) "author": author.trim(),
      if (genre != null) "genre": genre.trim(),
      "copiesTotal": ?copiesTotal,
    };
    final response = await _patch(
      Uri.parse("$_baseUrl/api/admin/books/$bookId"),
      headers: {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      },
      body: jsonEncode(payload),
    );
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Ubah buku gagal (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    return Book.fromJson(Map<String, dynamic>.from(decoded["book"] as Map));
  }

  Future<void> deleteAdminBook(String token, String bookId) async {
    final response = await _delete(
      Uri.parse("$_baseUrl/api/admin/books/$bookId"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Hapus buku gagal (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
  }

  Future<Loan> forceReturnLoan(String token, String loanId) async {
    final response = await _post(
      Uri.parse("$_baseUrl/api/admin/loans/$loanId/return"),
      headers: {"Authorization": "Bearer $token"},
    );
    final decoded = _decodeJson(response);
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        decoded["error"]?.toString() ??
            "Pengembalian gagal (${response.statusCode})",
        statusCode: response.statusCode,
      );
    }
    return Loan.fromJson(Map<String, dynamic>.from(decoded["loan"] as Map));
  }

  Future<List<Book>> fetchBooks(String search, {BookFilter? filter}) async {
    final trimmed = search.trim();
    final query = <String, String>{
      if (trimmed.isNotEmpty) "q": trimmed,
      ...?filter?.toQueryParameters(),
    };
    final uri = Uri.parse(
      "$_baseUrl/api/books",
    ).replace(queryParameters: query.isEmpty ? null : query);
    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw ApiException(
        "GET /api/books failed: ${response.statusCode}",
        statusCode: response.statusCode,
      );
    }
    final decoded = _decodeJson(response);
    final rawBooks = decoded["books"] as List<dynamic>? ?? const [];
    return rawBooks
        .map((item) => Book.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<PagedBooks> fetchBooksPaged(
    String search,
    int page,
    int limit, {
    BookFilter? filter,
  }) async {
    final trimmed = search.trim();
    final query = <String, String>{
      "page": "$page",
      "limit": "$limit",
      if (trimmed.isNotEmpty) "q": trimmed,
      ...?filter?.toQueryParameters(),
    };
    final uri = Uri.parse(
      "$_baseUrl/api/books",
    ).replace(queryParameters: query);
    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw ApiException(
        "GET /api/books failed: ${response.statusCode}",
        statusCode: response.statusCode,
      );
    }
    return PagedBooks.fromJson(_decodeJson(response));
  }

  Future<List<String>> fetchGenres() async {
    final uri = Uri.parse("$_baseUrl/api/books/genres");
    final response = await _get(uri);
    if (response.statusCode != 200) {
      throw ApiException(
        "GET /api/books/genres failed: ${response.statusCode}",
        statusCode: response.statusCode,
      );
    }
    final decoded = _decodeJson(response);
    final rawGenres = decoded["genres"] as List<dynamic>? ?? const [];
    return rawGenres
        .map((item) => item.toString().trim())
        .where((item) => item.isNotEmpty)
        .toList();
  }
}

class ApiException implements Exception {
  ApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}
