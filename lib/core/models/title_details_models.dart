import 'media_models.dart';

class TitleGenre {
  const TitleGenre({required this.id, required this.name});

  final int id;
  final String name;

  factory TitleGenre.fromJson(Map<String, dynamic> json) => TitleGenre(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
      );
}

class TitleCountry {
  const TitleCountry({required this.code, required this.name});

  final String code;
  final String name;

  factory TitleCountry.fromJson(Map<String, dynamic> json) => TitleCountry(
        code: json['code'] as String? ?? '',
        name: json['name'] as String? ?? '',
      );
}

class TitleCompany {
  const TitleCompany({
    required this.id,
    required this.name,
    this.logo,
  });

  final int id;
  final String name;
  final ImagePair? logo;

  factory TitleCompany.fromJson(Map<String, dynamic> json) => TitleCompany(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        logo: ImagePair.fromJson(json['logo']),
      );
}

class TitlePerson {
  const TitlePerson({
    required this.id,
    required this.name,
    this.role,
    this.photo,
  });

  final int id;
  final String name;
  final String? role;
  final ImagePair? photo;

  factory TitlePerson.fromJson(Map<String, dynamic> json) => TitlePerson(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        role: (json['character'] ?? json['job']) as String?,
        photo: ImagePair.fromJson(json['photo']),
      );
}

class TitleTrailer {
  const TitleTrailer({
    required this.key,
    required this.name,
    required this.type,
    this.lang,
    this.official = false,
    this.publishedAt,
    this.duration,
    this.streamUrl,
    this.thumbnail,
  });

  final String key;
  final String name;
  final String type;
  final String? lang;
  final bool official;
  final String? publishedAt;
  final int? duration;
  final String? streamUrl;
  final ImagePair? thumbnail;

  factory TitleTrailer.fromJson(Map<String, dynamic> json) => TitleTrailer(
        key: json['key'] as String? ?? '',
        name: json['name'] as String? ?? '',
        type: json['type'] as String? ?? 'Trailer',
        lang: json['lang'] as String?,
        official: json['official'] as bool? ?? false,
        publishedAt: json['published_at'] as String?,
        duration: (json['duration'] as num?)?.toInt(),
        streamUrl: json['stream_url'] as String?,
        thumbnail: ImagePair.fromJson(json['thumbnail']),
      );
}

class TitleSeason {
  const TitleSeason({
    required this.id,
    required this.seasonNumber,
    required this.name,
    required this.episodeCount,
    this.overview,
    this.airDate,
    this.rating,
    this.poster,
  });

  final int id;
  final int seasonNumber;
  final String name;
  final int episodeCount;
  final String? overview;
  final String? airDate;
  final double? rating;
  final ImagePair? poster;

  factory TitleSeason.fromJson(Map<String, dynamic> json) => TitleSeason(
        id: (json['id'] as num).toInt(),
        seasonNumber: (json['season_number'] as num).toInt(),
        name: json['name'] as String? ?? '',
        episodeCount: (json['episode_count'] as num?)?.toInt() ?? 0,
        overview: json['overview'] as String?,
        airDate: json['air_date'] as String?,
        rating: (json['rating'] as num?)?.toDouble(),
        poster: ImagePair.fromJson(json['poster']),
      );
}

class TitleCollection {
  const TitleCollection({
    required this.id,
    required this.name,
    this.overview,
    this.parts = const [],
  });

  final int id;
  final String name;
  final String? overview;
  final List<MediaCardItem> parts;

  factory TitleCollection.fromJson(Map<String, dynamic> json) => TitleCollection(
        id: (json['id'] as num).toInt(),
        name: json['name'] as String? ?? '',
        overview: json['overview'] as String?,
        parts: (json['parts'] as List<dynamic>? ?? const [])
            .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class TitleDetailsData {
  const TitleDetailsData({
    required this.type,
    required this.lang,
    required this.ids,
    required this.ratings,
    required this.title,
    this.originalTitle,
    this.tagline,
    this.overview,
    this.status,
    this.releaseDate,
    this.year,
    this.endYear,
    this.runtime,
    this.ageRating,
    this.originalLanguage,
    this.genres = const [],
    this.countries = const [],
    this.budget,
    this.revenue,
    this.companies = const [],
    this.collection,
    this.seasonsCount,
    this.episodesCount,
    this.seasons = const [],
    this.poster,
    this.backdrop,
    this.logo,
    this.logoLang,
    this.stills = const [],
    this.trailers = const [],
    this.cast = const [],
    this.directors = const [],
    this.writers = const [],
    this.producers = const [],
    this.composers = const [],
    this.cinematographers = const [],
    this.recommendations = const [],
    this.similar = const [],
  });

  final String type;
  final String lang;
  final MediaIds ids;
  final MediaRatings ratings;
  final String title;
  final String? originalTitle;
  final String? tagline;
  final String? overview;
  final String? status;
  final String? releaseDate;
  final int? year;
  final int? endYear;
  final int? runtime;
  final String? ageRating;
  final String? originalLanguage;
  final List<TitleGenre> genres;
  final List<TitleCountry> countries;
  final int? budget;
  final int? revenue;
  final List<TitleCompany> companies;
  final TitleCollection? collection;
  final int? seasonsCount;
  final int? episodesCount;
  final List<TitleSeason> seasons;
  final ImagePair? poster;
  final ImagePair? backdrop;
  final ImagePair? logo;
  final String? logoLang;
  final List<ImagePair> stills;
  final List<TitleTrailer> trailers;
  final List<TitlePerson> cast;
  final List<TitlePerson> directors;
  final List<TitlePerson> writers;
  final List<TitlePerson> producers;
  final List<TitlePerson> composers;
  final List<TitlePerson> cinematographers;
  final List<MediaCardItem> recommendations;
  final List<MediaCardItem> similar;

  factory TitleDetailsData.fromJson(Map<String, dynamic> json) {
    final images = json['images'] as Map<String, dynamic>? ?? const {};
    final crew = json['crew'] as Map<String, dynamic>? ?? const {};

    return TitleDetailsData(
      type: json['type'] as String? ?? 'movie',
      lang: json['lang'] as String? ?? 'ru',
      ids: MediaIds.fromJson(json['ids'] as Map<String, dynamic>),
      ratings: MediaRatings.fromJson(json['ratings'] as Map<String, dynamic>),
      title: json['title'] as String? ?? '',
      originalTitle: json['original_title'] as String?,
      tagline: json['tagline'] as String?,
      overview: json['overview'] as String?,
      status: json['status'] as String?,
      releaseDate: json['release_date'] as String?,
      year: (json['year'] as num?)?.toInt(),
      endYear: (json['end_year'] as num?)?.toInt(),
      runtime: (json['runtime'] as num?)?.toInt(),
      ageRating: json['age_rating'] as String?,
      originalLanguage: json['original_language'] as String?,
      genres: (json['genres'] as List<dynamic>? ?? const [])
          .map((e) => TitleGenre.fromJson(e as Map<String, dynamic>))
          .toList(),
      countries: (json['countries'] as List<dynamic>? ?? const [])
          .map((e) => TitleCountry.fromJson(e as Map<String, dynamic>))
          .toList(),
      budget: (json['budget'] as num?)?.toInt(),
      revenue: (json['revenue'] as num?)?.toInt(),
      companies: (json['production_companies'] as List<dynamic>? ?? const [])
          .map((e) => TitleCompany.fromJson(e as Map<String, dynamic>))
          .toList(),
      collection: json['collection'] is Map<String, dynamic>
          ? TitleCollection.fromJson(json['collection'] as Map<String, dynamic>)
          : null,
      seasonsCount: (json['seasons_count'] as num?)?.toInt(),
      episodesCount: (json['episodes_count'] as num?)?.toInt(),
      seasons: (json['seasons'] as List<dynamic>? ?? const [])
          .map((e) => TitleSeason.fromJson(e as Map<String, dynamic>))
          .toList(),
      poster: ImagePair.fromJson(images['poster']),
      backdrop: ImagePair.fromJson(images['backdrop']),
      logo: ImagePair.fromJson(images['logo']),
      logoLang: images['logo_lang'] as String?,
      stills: (images['stills'] as List<dynamic>? ?? const [])
          .map(ImagePair.fromJson)
          .whereType<ImagePair>()
          .toList(),
      trailers: (json['trailers'] as List<dynamic>? ?? const [])
          .map((e) => TitleTrailer.fromJson(e as Map<String, dynamic>))
          .toList(),
      cast: (json['cast'] as List<dynamic>? ?? const [])
          .map((e) => TitlePerson.fromJson(e as Map<String, dynamic>))
          .toList(),
      directors: (crew['directors'] as List<dynamic>? ?? const [])
          .map((e) => TitlePerson.fromJson(e as Map<String, dynamic>))
          .toList(),
      writers: (crew['writers'] as List<dynamic>? ?? const [])
          .map((e) => TitlePerson.fromJson(e as Map<String, dynamic>))
          .toList(),
      producers: (crew['producers'] as List<dynamic>? ?? const [])
          .map((e) => TitlePerson.fromJson(e as Map<String, dynamic>))
          .toList(),
      composers: (crew['composers'] as List<dynamic>? ?? const [])
          .map((e) => TitlePerson.fromJson(e as Map<String, dynamic>))
          .toList(),
      cinematographers: (crew['cinematographers'] as List<dynamic>? ?? const [])
          .map((e) => TitlePerson.fromJson(e as Map<String, dynamic>))
          .toList(),
      recommendations: (json['recommendations'] as List<dynamic>? ?? const [])
          .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      similar: (json['similar'] as List<dynamic>? ?? const [])
          .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
