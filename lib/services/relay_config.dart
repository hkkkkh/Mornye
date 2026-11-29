/// Built-in relay for music hosts blocked from Iran.
///
/// The relay is an intermediary server the app uses to reach music
/// services (Spotify, Deezer, iTunes, …) that are unreachable from Iran
/// without a VPN. The user never supplies a proxy address: the relay URL
/// is baked in, and every relayed request falls back to a direct request
/// when the relay fails, so with the user's own VPN on the app still
/// works when the relay is down.
///
/// The relay is relay-first, direct-on-failure everywhere it is used:
/// the Rust network stack (extension traffic), the preview lookup and
/// the preview/main players. Local and private targets (LAN media
/// servers, the loopback proxy, local files) are never relayed.
class RelayConfig {
  /// Base URL of the relay server (live on Railway).
  static const baseUrl = 'https://mornye-fa-relay-production.up.railway.app';

  /// Whether the relay is enabled (mirrors the `relayEnabled` setting).
  static bool enabled = true;

  static bool get isActive => enabled && baseUrl.isNotEmpty;

  /// Relay URL for an API call: `{base}/m/{host}{path}{?query}`.
  /// Returns the original URL unchanged when the relay is off or the
  /// URL must stay direct.
  static Uri apiUrl(Uri uri) {
    if (!isActive) return uri;
    if (!_isRelayable(uri)) return uri;
    final path = '/m/${uri.authority}${uri.path}';
    return Uri.parse(baseUrl)
        .replace(path: path, query: uri.hasQuery ? uri.query : null);
  }

  /// Relay URL for an audio stream: `{base}/audio?u={encoded url}`.
  /// Returns the original URL unchanged when the relay is off or the
  /// URL must stay direct (local/loopback/private targets).
  static String audioUrl(String url) {
    if (!isActive) return url;
    final uri = Uri.tryParse(url);
    if (uri == null || !_isRelayable(uri)) return url;
    return '$baseUrl/audio?u=${Uri.encodeComponent(url)}';
  }

  static bool _isRelayable(Uri uri) {
    if (uri.scheme != 'https' && uri.scheme != 'http') return false;
    if (uri.host.isEmpty) return false;
    final host = uri.host.toLowerCase();
    // Never relay local targets: the relay cannot reach them.
    if (host == 'localhost' ||
        host == '::1' ||
        host.endsWith('.local') ||
        host.startsWith('127.') ||
        host.startsWith('10.') ||
        host.startsWith('192.168.') ||
        _isCarrierGradeNat(host)) {
      return false;
    }
    return true;
  }

  static bool _isCarrierGradeNat(String host) {
    if (!host.startsWith('172.')) return false;
    final second = int.tryParse(host.split('.')[1]);
    return second != null && second >= 16 && second <= 31;
  }
}
