import type { Lang } from '../types/env';

export interface LangConfig {
  lang: Lang;
  tmdbLang: string;
  imageLanguages: string;
  videoLanguages: string;
  countryPriority: string[];
}

export function resolveLang(queryLang?: string, acceptLanguage?: string): LangConfig {
  const raw = (queryLang ?? acceptLanguage ?? 'ru').toLowerCase().trim();
  const lang: Lang = raw.startsWith('en') ? 'en' : 'ru';

  if (lang === 'en') {
    return {
      lang: 'en',
      tmdbLang: 'en-US',
      imageLanguages: 'en,null',
      videoLanguages: 'en',
      countryPriority: ['US', 'GB'],
    };
  }

  return {
    lang: 'ru',
    tmdbLang: 'ru-RU',
    imageLanguages: 'ru,en,null',
    videoLanguages: 'ru,en',
    countryPriority: ['RU', 'US'],
  };
}
