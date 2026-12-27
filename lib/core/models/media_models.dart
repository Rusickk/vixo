/// Dual image URLs provided by Vixo API (proxied via wsrv.nl + direct TMDB).
class ImagePair {
  const ImagePair({
    required this.proxy,
    required this.direct,
  });

  final String proxy;
  final String direct;

  String primary({required bool useProxy}) => useProxy ? proxy : direct;
  String fallback({required bool useProxy}) => useProxy ? direct : proxy;

  static ImagePair? fromJson(Object? json) {
    if (json is! Map<String, dynamic>) return null;
    final proxy = json['proxy'] as String?;
    final direct = json['direct'] as String?;
    if (proxy == null || direct == null) return null;
    return ImagePair(proxy: proxy, direct: direct);
  }
}

class MediaIds {
  const MediaIds({
    required this.tmdb,
    this.imdb,
    this.kp,
  });

  final int tmdb;
  final String? imdb;
  final int? kp;

  factory MediaIds.fromJson(Map<String, dynamic> json) {
    return MediaIds(
      tmdb: (json['tmdb'] as num).toInt(),
      imdb: json['imdb'] as String?,
      kp: (json['kp'] as num?)?.toInt(),
    );
  }
}

class MediaRatings {
  const MediaRatings({
    this.tmdb,
    this.voteCount = 0,
    this.imdb,
    this.kp,
  });

  final double? tmdb;
  final int voteCount;
  final double? imdb;
  final double? kp;

  factory MediaRatings.fromJson(Map<String, dynamic> json) {
    return MediaRatings(
      tmdb: (json['tmdb'] as num?)?.toDouble(),
      voteCount: (json['vote_count'] as num?)?.toInt() ?? 0,
      imdb: (json['imdb'] as num?)?.toDouble(),
      kp: (json['kp'] as num?)?.toDouble(),
    );
  }
}

class MediaCardItem {
  const MediaCardItem({
    required this.type,
    required this.ids,
    required this.ratings,
    required this.title,
    this.originalTitle,
    this.year,
    this.poster,
    this.backdrop,
  });

  final String type; // 'movie' | 'tv'
  final MediaIds ids;
  final MediaRatings ratings;
  final String title;
  final String? originalTitle;
  final int? year;
  final ImagePair? poster;
  final ImagePair? backdrop;

  factory MediaCardItem.fromJson(Map<String, dynamic> json) {
    final images = json['images'] as Map<String, dynamic>? ?? const {};
    return MediaCardItem(
      type: json['type'] as String? ?? 'movie',
      ids: MediaIds.fromJson(json['ids'] as Map<String, dynamic>),
      ratings: MediaRatings.fromJson(json['ratings'] as Map<String, dynamic>),
      title: json['title'] as String? ?? '',
      originalTitle: json['original_title'] as String?,
      year: (json['year'] as num?)?.toInt(),
      poster: ImagePair.fromJson(images['poster']),
      backdrop: ImagePair.fromJson(images['backdrop']),
    );
  }
}

class HeroSlideItem {
  const HeroSlideItem({
    required this.type,
    required this.ids,
    required this.title,
    this.year,
    this.overview,
    this.backdrop,
    this.poster,
    this.logo,
    this.logoLang,
  });

  final String type;
  final MediaIds ids;
  final String title;
  final int? year;
  final String? overview;
  final ImagePair? backdrop;
  final ImagePair? poster;
  final ImagePair? logo;
  final String? logoLang;

  factory HeroSlideItem.fromJson(Map<String, dynamic> json) {
    final images = json['images'] as Map<String, dynamic>? ?? const {};
    return HeroSlideItem(
      type: json['type'] as String? ?? 'movie',
      ids: MediaIds.fromJson(json['ids'] as Map<String, dynamic>),
      title: json['title'] as String? ?? '',
      year: (json['year'] as num?)?.toInt(),
      overview: json['overview'] as String?,
      backdrop: ImagePair.fromJson(images['backdrop']),
      poster: ImagePair.fromJson(images['poster']),
      logo: ImagePair.fromJson(images['logo']),
      logoLang: images['logo_lang'] as String?,
    );
  }
}

class HomeFeedData {
  const HomeFeedData({
    required this.lang,
    required this.hero,
    required this.movies,
    required this.tv,
  });

  final String lang;
  final List<HeroSlideItem> hero;
  final List<MediaCardItem> movies;
  final List<MediaCardItem> tv;

  factory HomeFeedData.fromJson(Map<String, dynamic> json) {
    final heroRaw = (json['hero'] as List<dynamic>? ?? const []);
    final sections = json['sections'] as Map<String, dynamic>? ?? const {};
    final moviesRaw = (sections['movies'] as List<dynamic>? ?? const []);
    final tvRaw = (sections['tv'] as List<dynamic>? ?? const []);

    return HomeFeedData(
      lang: json['lang'] as String? ?? 'ru',
      hero: heroRaw
          .map((e) => HeroSlideItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      movies: moviesRaw
          .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      tv: tvRaw
          .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
