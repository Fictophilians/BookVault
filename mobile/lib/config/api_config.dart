/// Resolved API base URL for the app.
///
/// Override at run/build time, e.g.:
/// `flutter run --dart-define=API_BASE_URL=https://bookvault.vercel.app`
/// or for a physical device on the local network:
/// `flutter run --dart-define=API_BASE_URL=http://192.168.x.x:4000`
///
/// The value must NOT include the `/api` suffix; the client appends paths.
const apiBaseUrl = String.fromEnvironment(
  "API_BASE_URL",
  defaultValue: "http://10.0.2.2:4000",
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
