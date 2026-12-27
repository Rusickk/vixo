import 'media_models.dart';

class FilmographyItem {
  const FilmographyItem({
    required this.id,
    required this.type,
    required this.title,
    this.originalTitle,
    this.year,
    this.role,
    this.rating,
  });

  final int id;
  final String type; // 'movie' | 'tv'
  final String title;
  final String? originalTitle;
  final int? year;
  final String? role;
  final double? rating;

  factory FilmographyItem.fromJson(Map<String, dynamic> json) =>
      FilmographyItem(
        id: (json['id'] as num).toInt(),
        type: json['type'] as String? ?? 'movie',
        title: json['title'] as String? ?? '',
        originalTitle: json['original_title'] as String?,
        year: (json['year'] as num?)?.toInt(),
        role: json['role'] as String?,
        rating: (json['rating'] as num?)?.toDouble(),
      );
}

class FilmographyGroup {
  const FilmographyGroup({
    required this.key,
    required this.label,
    required this.items,
  });

  final String key;
  final String label;
  final List<FilmographyItem> items;
}

class PersonDetailsData {
  const PersonDetailsData({
    required this.id,
    required this.lang,
    required this.name,
    this.imdbId,
    this.biography,
    this.birthday,
    this.deathday,
    this.placeOfBirth,
    this.totalProjects = 0,
    this.photo,
    this.movies = const [],
    this.tv = const [],
    this.filmographyGroups = const [],
  });

  final int id;
  final String lang;
  final String name;
  final String? imdbId;
  final String? biography;
  final String? birthday;
  final String? deathday;
  final String? placeOfBirth;
  final int totalProjects;
  final ImagePair? photo;
  final List<MediaCardItem> movies;
  final List<MediaCardItem> tv;
  final List<FilmographyGroup> filmographyGroups;

  factory PersonDetailsData.fromJson(Map<String, dynamic> json) {
    final filmRaw = json['filmography'] as Map<String, dynamic>? ?? const {};

    List<FilmographyItem> parseList(String key) {
      return (filmRaw[key] as List<dynamic>? ?? const [])
          .map((e) => FilmographyItem.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final groupDefs = <(String, String)>[
      ('acting', 'Актёр'),
      ('directing', 'Режиссёр'),
      ('writing', 'Сценарист'),
      ('production', 'Продюсер'),
      ('other', 'Другое'),
    ];

    final groups = <FilmographyGroup>[];
    for (final (key, label) in groupDefs) {
      final items = parseList(key);
      if (items.isNotEmpty) {
        groups.add(FilmographyGroup(key: key, label: label, items: items));
      }
    }

    return PersonDetailsData(
      id: (json['id'] as num).toInt(),
      lang: json['lang'] as String? ?? 'ru',
      name: json['name'] as String? ?? '',
      imdbId: json['imdb_id'] as String?,
      biography: json['biography'] as String?,
      birthday: json['birthday'] as String?,
      deathday: json['deathday'] as String?,
      placeOfBirth: json['place_of_birth'] as String?,
      totalProjects: (json['total_projects'] as num?)?.toInt() ?? 0,
      photo: ImagePair.fromJson(json['photo']),
      movies: (json['movies'] as List<dynamic>? ?? const [])
          .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      tv: (json['tv'] as List<dynamic>? ?? const [])
          .map((e) => MediaCardItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      filmographyGroups: groups,
    );
  }
}
