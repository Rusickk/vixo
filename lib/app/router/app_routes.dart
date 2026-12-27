/// Route path constants for Vixo.
abstract final class AppRoutes {
  static const String home = '/home';
  static const String catalog = '/catalog';
  static const String library = '/library';
  static const String more = '/more';
  static const String profile = '/profile';

  static const String title = '/title/:type/:id';
  static const String person = '/person/:id';
  static const String settings = '/settings';
  static const String downloads = '/downloads';
  static const String dev = '/dev';
  static const String player = '/player';

  static String titlePath(String type, int id) => '/title/$type/$id';
  static String personPath(int id) => '/person/$id';
  static String playerPath(String url, {String? title, String? subtitle}) {
    final params = <String, String>{'url': url};
    if (title != null && title.isNotEmpty) params['title'] = title;
    if (subtitle != null && subtitle.isNotEmpty) params['subtitle'] = subtitle;
    return Uri(path: player, queryParameters: params).toString();
  }

  static String youtubePlayerPath(
    String youtubeKey, {
    String? title,
    String? subtitle,
  }) {
    final params = <String, String>{'yt': youtubeKey};
    if (title != null && title.isNotEmpty) params['title'] = title;
    if (subtitle != null && subtitle.isNotEmpty) params['subtitle'] = subtitle;
    return Uri(path: player, queryParameters: params).toString();
  }
}
