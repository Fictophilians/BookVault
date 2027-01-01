import "dart:async";
import "dart:io";

import "package:bookvault/models/book_filter.dart";
import "package:bookvault/services/api_client.dart";
import "package:flutter_test/flutter_test.dart";
import "package:http/http.dart" as http;
import "package:http/testing.dart";

void main() {
  test("translates SocketException into a friendly Indonesian message", () async {
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((_) async {
        throw const SocketException("Failed host lookup");
      }),
    );

    await expectLater(
      client.loginSession("adi@example.com", "rahasia123"),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          "message",
          "Tidak bisa terhubung ke server. Periksa koneksi internet kamu dan coba lagi.",
        ),
      ),
    );
  });

  test("translates ClientException into a friendly Indonesian message", () async {
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((_) async {
        throw http.ClientException("Failed host lookup");
      }),
    );

    await expectLater(
      client.fetchBooks(""),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          "message",
          contains("Tidak bisa terhubung ke server"),
        ),
      ),
    );
  });

  test("translates TimeoutException into a friendly Indonesian message", () async {
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((_) async {
        throw TimeoutException("slow");
      }),
    );

    await expectLater(
      client.fetchMe("tok"),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          "message",
          contains("terlalu lama"),
        ),
      ),
    );
  });

  test("translates invalid JSON body into ApiException", () async {
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((_) async => http.Response("<html>oops</html>", 502)),
    );

    await expectLater(
      client.loginSession("adi@example.com", "rahasia123"),
      throwsA(
        isA<ApiException>()
            .having((e) => e.message, "message", contains("tidak valid"))
            .having((e) => e.statusCode, "statusCode", 502),
      ),
    );
  });

  test("preserves HTTP statusCode on avatar upload errors", () async {
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient(
        (_) async => http.Response(
          '{"error":"Foto terlalu besar. Maksimal 300KB."}',
          413,
          headers: {"content-type": "application/json"},
        ),
      ),
    );

    await expectLater(
      client.uploadAvatar("tok", "data:image/jpeg;base64,abc"),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, "statusCode", 413)
            .having((e) => e.message, "message", contains("300KB")),
      ),
    );
  });

  test("serializes BookFilter params on fetchBooks and fetchBooksPaged", () async {
    final seenUris = <Uri>[];
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((request) async {
        seenUris.add(request.url);
        return http.Response(
          '{"books":[],"page":2,"limit":12,"total":0,"totalPages":0}',
          200,
          headers: {"content-type": "application/json"},
        );
      }),
    );

    const filter = BookFilter(
      genre: "Novel Sejarah",
      availableOnly: true,
      sort: BookSort.newest,
    );
    await client.fetchBooks(" bumi ", filter: filter);
    await client.fetchBooksPaged("bumi", 2, 12, filter: filter);
    await client.fetchBooks("", filter: BookFilter.empty);

    expect(seenUris[0].queryParameters, {
      "q": "bumi",
      "genre": "Novel Sejarah",
      "available": "true",
      "sort": "newest",
    });
    expect(seenUris[1].queryParameters, {
      "page": "2",
      "limit": "12",
      "q": "bumi",
      "genre": "Novel Sejarah",
      "available": "true",
      "sort": "newest",
    });
    expect(seenUris[2].queryParameters, isEmpty);
  });

  test("fetchGenres returns trimmed non-empty genre list and handles errors", () async {
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient(
        (_) async => http.Response(
          '{"genres":["Fantasi"," Novel ",""]}',
          200,
          headers: {"content-type": "application/json"},
        ),
      ),
    );
    expect(await client.fetchGenres(), ["Fantasi", "Novel"]);

    final failingClient = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((_) async => http.Response("{}", 500)),
    );
    await expectLater(
      failingClient.fetchGenres(),
      throwsA(
        isA<ApiException>().having((e) => e.statusCode, "statusCode", 500),
      ),
    );
  });

  test("updateAdminBookCopies sends PATCH and preserves 409 statusCode", () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          '{"book":{"id":"b1","title":"Laskar","author":"Andrea","genre":"Novel","copiesTotal":5,"availableCopies":4}}',
          200,
          headers: {"content-type": "application/json"},
        );
      }),
    );

    final updated = await client.updateAdminBookCopies("tok", "b1", 5);
    expect(captured.method, "PATCH");
    expect(captured.url.path, "/api/admin/books/b1");
    expect(captured.headers["authorization"], "Bearer tok");
    expect(captured.body, '{"copiesTotal":5}');
    expect(updated.copiesTotal, 5);
    expect(updated.availableCopies, 4);

    final conflictClient = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient(
        (_) async => http.Response(
          '{"error":"Jumlah salinan tidak boleh kurang dari 2 pinjaman aktif."}',
          409,
          headers: {"content-type": "application/json"},
        ),
      ),
    );
    await expectLater(
      conflictClient.updateAdminBookCopies("tok", "b1", 1),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, "statusCode", 409)
            .having((e) => e.message, "message", contains("2 pinjaman aktif")),
      ),
    );
  });

  test("renewLoan sends POST and preserves 409 statusCode", () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          '{"loan":{"id":"l1","bookId":"b1","userId":"u1","borrowedAt":"2026-12-01T00:00:00Z","dueAt":"2026-12-15T00:00:00Z"}}',
          200,
          headers: {"content-type": "application/json"},
        );
      }),
    );

    final renewed = await client.renewLoan("tok", "l1");
    expect(captured.method, "POST");
    expect(captured.url.path, "/api/loans/l1/renew");
    expect(captured.headers["authorization"], "Bearer tok");
    expect(renewed.isRenewed, isTrue);

    final conflictClient = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient(
        (_) async => http.Response(
          '{"error":"Pinjaman sudah pernah diperpanjang (maksimal 1 kali)."}',
          409,
          headers: {"content-type": "application/json"},
        ),
      ),
    );
    await expectLater(
      conflictClient.renewLoan("tok", "l1"),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, "statusCode", 409)
            .having((e) => e.message, "message", contains("diperpanjang")),
      ),
    );
  });

  test("updateProfileName sends PATCH and changePassword sends PUT", () async {
    final seen = <http.Request>[];
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((request) async {
        seen.add(request);
        if (request.url.path == "/api/auth/me") {
          return http.Response(
            '{"user":{"id":"u1","name":"Adi Baru","email":"a@b.c","role":"STUDENT"}}',
            200,
            headers: {"content-type": "application/json"},
          );
        }
        return http.Response(
          '{"ok":true}',
          200,
          headers: {"content-type": "application/json"},
        );
      }),
    );

    final updated = await client.updateProfileName("tok", "  Adi Baru  ");
    expect(updated.name, "Adi Baru");
    expect(seen[0].method, "PATCH");
    expect(seen[0].url.path, "/api/auth/me");
    expect(seen[0].body, '{"name":"Adi Baru"}');

    await client.changePassword(
      "tok",
      currentPassword: "old-password",
      newPassword: "new-password-1",
    );
    expect(seen[1].method, "PUT");
    expect(seen[1].url.path, "/api/auth/password");
    expect(
      seen[1].body,
      '{"currentPassword":"old-password","newPassword":"new-password-1"}',
    );
  });

  test("fetchAdminStats sends GET and parses library summary counts", () async {
    late http.Request captured;
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((request) async {
        captured = request;
        return http.Response(
          '{"stats":{"totalBooks":30,"totalCopies":64,"availableCopies":58,"activeLoans":6,"overdueLoans":2,"totalFines":5000}}',
          200,
          headers: {"content-type": "application/json"},
        );
      }),
    );

    final stats = await client.fetchAdminStats("admin-tok");
    expect(captured.method, "GET");
    expect(captured.url.path, "/api/admin/stats");
    expect(captured.headers["authorization"], "Bearer admin-tok");
    expect(stats.totalBooks, 30);
    expect(stats.totalCopies, 64);
    expect(stats.availableCopies, 58);
    expect(stats.activeLoans, 6);
    expect(stats.overdueLoans, 2);
    expect(stats.totalFines, 5000);
  });

  test("updateAdminBook sends PATCH metadata and deleteAdminBook sends DELETE", () async {
    final seen = <http.Request>[];
    final client = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient((request) async {
        seen.add(request);
        if (request.method == "PATCH") {
          return http.Response(
            '{"book":{"id":"b1","title":"Baru","author":"Penulis","genre":"Novel","copiesTotal":4,"availableCopies":3}}',
            200,
            headers: {"content-type": "application/json"},
          );
        }
        return http.Response(
          '{"ok":true,"id":"b1"}',
          200,
          headers: {"content-type": "application/json"},
        );
      }),
    );

    final updated = await client.updateAdminBook(
      "tok",
      "b1",
      title: "  Baru  ",
      author: "Penulis",
      genre: "Novel",
      copiesTotal: 4,
    );
    expect(updated.title, "Baru");
    expect(seen[0].method, "PATCH");
    expect(seen[0].url.path, "/api/admin/books/b1");

    await client.deleteAdminBook("tok", "b1");
    expect(seen[1].method, "DELETE");
    expect(seen[1].url.path, "/api/admin/books/b1");

    final conflict = ApiClient(
      baseUrl: "https://example.invalid",
      client: MockClient(
        (_) async => http.Response(
          '{"error":"Buku tidak bisa dihapus karena sudah memiliki riwayat pinjaman."}',
          409,
          headers: {"content-type": "application/json"},
        ),
      ),
    );
    await expectLater(
      conflict.deleteAdminBook("tok", "b1"),
      throwsA(
        isA<ApiException>()
            .having((e) => e.statusCode, "statusCode", 409)
            .having((e) => e.message, "message", contains("riwayat pinjaman")),
      ),
    );
  });
}
