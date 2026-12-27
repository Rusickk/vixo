import 'package:flutter/widgets.dart';

/// Supported application locales. Russian is the default.
enum VixoLocale { ru, en }

/// Complete, centralized RU / EN localization for Vixo.
class AppStrings {
  const AppStrings._(this.locale);

  final VixoLocale locale;

  static const AppStrings ru = AppStrings._(VixoLocale.ru);
  static const AppStrings en = AppStrings._(VixoLocale.en);

  static AppStrings of(BuildContext context) {
    final code = Localizations.maybeLocaleOf(context)?.languageCode;
    return code == 'en' ? en : ru;
  }

  bool get isRu => locale == VixoLocale.ru;

  String get appName => 'Vixo';

  // Navigation
  String get navHome => isRu ? 'Главная' : 'Home';
  String get navCatalog => isRu ? 'Каталог' : 'Catalog';
  String get navLibrary => isRu ? 'Библиотека' : 'Library';
  String get navMore => isRu ? 'Ещё' : 'More';
  String get navProfile => isRu ? 'Профиль' : 'Profile';
  String get navSettings => isRu ? 'Настройки' : 'Settings';
  String get navDownloads => isRu ? 'Загрузки' : 'Downloads';

  // Sidebar
  String get collapseSidebar => isRu ? 'Свернуть меню' : 'Collapse sidebar';
  String get expandSidebar => isRu ? 'Развернуть меню' : 'Expand sidebar';

  // Common sections & states
  String get movies => isRu ? 'Фильмы' : 'Movies';
  String get tvShows => isRu ? 'Сериалы' : 'TV Shows';
  String get retry => isRu ? 'Повторить' : 'Retry';
  String get failedToLoad =>
      isRu ? 'Не удалось загрузить данные' : 'Failed to load data';
  String get nothingFound => isRu ? 'Ничего не найдено' : 'Nothing found';

  // Catalog / Search
  String get searchHint =>
      isRu ? 'Поиск фильмов и сериалов' : 'Search movies and TV shows';
  String get searchFailed =>
      isRu ? 'Не удалось выполнить поиск' : 'Search failed';

  // Actions
  String get watch => isRu ? 'Смотреть' : 'Watch';
  String get trailer => isRu ? 'Трейлер' : 'Trailer';
  String get trailers => isRu ? 'Трейлеры' : 'Trailers';
  String get teasers => isRu ? 'Тизеры' : 'Teasers';
  String get otherVideos => isRu ? 'Остальное' : 'Other';
  String get add => isRu ? 'Добавить' : 'Add';
  String get inList => isRu ? 'В списке' : 'In list';
  String get download => isRu ? 'Скачать' : 'Download';

  String localizeTrailerType(String type) {
    if (!isRu) return type;
    return switch (type.toLowerCase()) {
      'trailer' => 'Трейлер',
      'teaser' => 'Тизер',
      'clip' => 'Клип',
      'featurette' => 'Фичуретка',
      'opening credits' => 'Заставка',
      'behind the scenes' => 'За кадром',
      'bloopers' => 'Неудачные дубли',
      'recap' => 'Краткий пересказ',
      _ => type,
    };
  }

  // Title page
  String get failedToLoadTitle =>
      isRu ? 'Не удалось загрузить информацию' : 'Failed to load title info';
  String get originalTitle => isRu ? 'Оригинал' : 'Original';
  String get originalName =>
      isRu ? 'Оригинальное название' : 'Original title';
  String get yearLabel => isRu ? 'Год' : 'Year';
  String get durationLabel => isRu ? 'Длительность' : 'Duration';
  String get countriesLabel => isRu ? 'Страны' : 'Countries';
  String get genresLabel => isRu ? 'Жанры' : 'Genres';
  String get readFurther => isRu ? 'Читать дальше' : 'Read more';
  String get seasonsAndEpisodes =>
      isRu ? 'Сезоны и серии' : 'Seasons & Episodes';
  String get country => isRu ? 'Страна' : 'Country';
  String get director => isRu ? 'Режиссёр' : 'Director';
  String get writers => isRu ? 'Сценарий' : 'Writers';
  String get budget => isRu ? 'Бюджет' : 'Budget';
  String get revenue => isRu ? 'Сборы' : 'Revenue';
  String get production => isRu ? 'Производство' : 'Production';
  String get status => isRu ? 'Статус' : 'Status';
  String get seasons => isRu ? 'Сезоны' : 'Seasons';
  String get cast => isRu ? 'Актёры' : 'Cast';
  String get directorsTab => isRu ? 'Режиссёры' : 'Directors';
  String get writersTab => isRu ? 'Сценаристы' : 'Writers';
  String get producersTab => isRu ? 'Продюсеры' : 'Producers';
  String get composersTab => isRu ? 'Композиторы' : 'Composers';
  String get cinematographersTab => isRu ? 'Операторы' : 'Cinematography';
  String get stills => isRu ? 'Кадры' : 'Stills';
  String get similar => isRu ? 'Похожее' : 'Similar';
  String episodesShort(int count) => isRu ? '$count сер.' : '$count ep.';

  String formatRuntime(int minutes, {required bool isTv}) {
    if (isTv) return isRu ? '~$minutes мин' : '~$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (isRu) {
      if (h == 0) return '$m мин';
      if (m == 0) return '$h ч';
      return '$h ч $m мин';
    } else {
      if (h == 0) return '${m}m';
      if (m == 0) return '${h}h';
      return '${h}h ${m}m';
    }
  }

  String localizeStatus(String raw) {
    if (!isRu) return raw;
    return switch (raw) {
      'Released' => 'Вышел',
      'Returning Series' => 'Выходит',
      'Ended' => 'Завершён',
      'Canceled' => 'Закрыт',
      'In Production' => 'В производстве',
      'Post Production' => 'Постпродакшн',
      'Planned' => 'Запланирован',
      _ => raw,
    };
  }

  // Person page
  String get failedToLoadPerson =>
      isRu ? 'Не удалось загрузить профиль' : 'Failed to load profile';
  String get birthday => isRu ? 'Дата рождения' : 'Birthday';
  String get deathday => isRu ? 'Дата смерти' : 'Died';
  String get placeOfBirth => isRu ? 'Место рождения' : 'Place of birth';
  String get totalProjects => isRu ? 'Все проекты' : 'All projects';
  String get biography => isRu ? 'Биография' : 'Biography';
  String get readMore => isRu ? 'Читать полностью' : 'Read more';
  String get collapse => isRu ? 'Свернуть' : 'Show less';
  String get filmography => isRu ? 'Фильмография' : 'Filmography';

  String filmographyRoleLabel(String key) {
    return switch (key) {
      'acting' => isRu ? 'Актёр' : 'Acting',
      'directing' => isRu ? 'Режиссёр' : 'Directing',
      'writing' => isRu ? 'Сценарист' : 'Writing',
      'production' => isRu ? 'Продюсер' : 'Production',
      _ => isRu ? 'Другое' : 'Other',
    };
  }

  String formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    if (isRu) {
      const months = [
        'января',
        'февраля',
        'марта',
        'апреля',
        'мая',
        'июня',
        'июля',
        'августа',
        'сентября',
        'октября',
        'ноября',
        'декабря',
      ];
      return '${dt.day} ${months[dt.month - 1]} ${dt.year}';
    } else {
      const months = [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'May',
        'Jun',
        'Jul',
        'Aug',
        'Sep',
        'Oct',
        'Nov',
        'Dec',
      ];
      return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
    }
  }

  // Settings page
  String get settingsLanguage => isRu ? 'Язык' : 'Language';
  String get settingsLanguageDesc => isRu
      ? 'Язык интерфейса, названий, описаний и логотипов'
      : 'Language for interface, titles, descriptions, and logos';
  String get settingsImageProxy => isRu ? 'Прокси картинок' : 'Image proxy';
  String get settingsImageProxyDesc => isRu
      ? 'Загружать постеры через wsrv.nl (для обхода блокировок TMDB)'
      : 'Load posters via wsrv.nl CDN proxy (bypass TMDB blocks)';
  String get settingsMica =>
      isRu ? 'Эффект Mica (Windows 11)' : 'Windows 11 Mica';
  String get settingsMicaDesc => isRu
      ? 'Заменить чёрный фон на системный полупрозрачный эффект Mica'
      : 'Replace pure black background with native Windows 11 Mica';
  String get settingsLargeBackdrop =>
      isRu ? 'Увеличенный фон в карточке' : 'Large title backdrop';
  String get settingsLargeBackdropDesc => isRu
      ? 'Растянуть верхний фон на странице фильма на половину экрана'
      : 'Expand the top backdrop to half-screen height on title pages';

  // Updates
  String get checkForUpdates =>
      isRu ? 'Проверить обновления' : 'Check for updates';
  String get checkingUpdates =>
      isRu ? 'Проверка обновлений...' : 'Checking for updates...';
  String get updateAvailable =>
      isRu ? 'Доступно OTA-обновление' : 'OTA update available';
  String updateFullReleaseAvailable(String tag) =>
      isRu ? 'Доступен релиз $tag' : 'Release $tag available';
  String get updateFullReleaseDesc => isRu
      ? 'Полное обновление приложения. Все настройки сохранятся.'
      : 'Full app update. All settings will be preserved.';
  String get updateFullReleaseWindowsDesc => isRu
      ? 'Скачается и установится новая версия. Закройте и откройте Vixo вручную. Настройки сохранятся.'
      : 'Downloads and installs the new version. Reopen Vixo manually. Settings are preserved.';
  String get updateUpToDate =>
      isRu ? 'Установлена последняя версия' : 'You are up to date';
  String get updateDownloading =>
      isRu ? 'Загрузка обновления...' : 'Downloading update...';
  String get updateExtracting =>
      isRu ? 'Распаковка обновления...' : 'Extracting update...';
  String get updateReadyRestart =>
      isRu ? 'Обновление загружено' : 'Update downloaded';
  String get updateReadyRestartDesc => isRu
      ? 'Закройте и откройте Vixo вручную, чтобы применить обновление.'
      : 'Close and reopen Vixo manually to apply the update.';
  String get updatePatchDesc => isRu
      ? 'Будет скачан только обновлённый код без переустановки приложения.'
      : 'Only the changed code will be downloaded without reinstalling the app.';
  String get updateNow => isRu ? 'Обновить' : 'Update now';
  String get downloadRelease => isRu ? 'Скачать релиз' : 'Download release';
  String get closeApp => isRu ? 'Закрыть Vixo' : 'Close Vixo';
  String get later => isRu ? 'Позже' : 'Later';
  String get updateError =>
      isRu ? 'Не удалось проверить обновления' : 'Failed to check for updates';
  String get updateNotConfigured => isRu
      ? 'Обновления активны в релизных сборках из GitHub'
      : 'Updates are active in release builds from GitHub';
  String get appVersion => isRu ? 'Версия' : 'Version';
  String get patchWord => isRu ? 'патч' : 'patch';

  // Video player
  String get videoUrlHint => isRu
      ? 'Ссылка на видео (MKV, MP4, M3U8...)'
      : 'Video URL (MKV, MP4, M3U8...)';
  String get audioTracks => isRu ? 'Аудиодорожка' : 'Audio track';
  String get subtitles => isRu ? 'Субтитры' : 'Subtitles';
  String get videoQuality => isRu ? 'Качество' : 'Quality';
  String get playbackSpeed => isRu ? 'Скорость' : 'Speed';
  String get autoLabel => isRu ? 'Авто' : 'Auto';
  String get offLabel => isRu ? 'Выкл' : 'Off';
  String get noTracks =>
      isRu ? 'Нет доступных дорожек' : 'No tracks available';
  String get playerError =>
      isRu ? 'Не удалось воспроизвести видео' : 'Failed to play video';
  String get lockScreen => isRu ? 'Блокировка' : 'Lock';
  String get unlockScreen => isRu ? 'Разблокировать' : 'Unlock';
  String get playerSettings => isRu ? 'Настройки' : 'Settings';
  String get aspectRatio => isRu ? 'Масштаб' : 'Aspect ratio';
  String get fitContain => isRu ? 'По экрану' : 'Fit';
  String get fitCover => isRu ? 'Заполнить' : 'Fill';
}
