/// Resolved API base URL for the app.
///
/// Default is the deployed backend, so a plain `flutter run` works on a
/// physical device, emulator, or desktop with no flag and no local server —
/// the same pattern as FadeIn. Override at run/build time only to target
/// something else, e.g. a local backend on the same network:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.x.x:4000`
///
/// The value must NOT include the `/api` suffix; the client appends paths.
const apiBaseUrl = String.fromEnvironment(
  "API_BASE_URL",
  // Current live deployment. Swap for the stable production domain once
  // `main` is promoted on Vercel (preview URLs are per-deployment).
  defaultValue: "https://bookvault-ht1x8xx49-team-adi3.vercel.app",
);

/// Trim trailing slashes so `https://host/` and `https://host` both yield
/// valid `$_baseUrl/api/...` URLs instead of a double slash.
String normalizeApiBaseUrl(String raw) {
  var value = raw.trim();
  while (value.endsWith("/")) {
    value = value.substring(0, value.length - 1);
  }
  return value;
}

final resolvedApiBaseUrl = normalizeApiBaseUrl(apiBaseUrl);
