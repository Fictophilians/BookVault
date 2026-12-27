import "dart:async";
import "dart:io";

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
}
