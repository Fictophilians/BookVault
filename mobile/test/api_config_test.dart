import "package:bookvault/config/api_config.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  group("normalizeApiBaseUrl", () {
    test("keeps a production URL without trailing slash unchanged", () {
      expect(
        normalizeApiBaseUrl("https://bookvault.vercel.app"),
        "https://bookvault.vercel.app",
      );
    });

    test("strips trailing slashes so paths do not double up", () {
      expect(
        normalizeApiBaseUrl("https://bookvault.vercel.app/"),
        "https://bookvault.vercel.app",
      );
      expect(
        normalizeApiBaseUrl("http://10.0.2.2:4000//"),
        "http://10.0.2.2:4000",
      );
    });

    test("trims surrounding whitespace", () {
      expect(
        normalizeApiBaseUrl("  https://bookvault.vercel.app  "),
        "https://bookvault.vercel.app",
      );
    });
  });
}
