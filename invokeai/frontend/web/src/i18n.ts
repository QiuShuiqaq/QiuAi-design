import i18n from 'i18next';
import Backend from 'i18next-http-backend';
import { initReactI18next } from 'react-i18next';

// TODO: Disabled for IDE performance issues with our translation JSON
// eslint-disable-next-line @typescript-eslint/ban-ts-comment
// @ts-ignore
import translationEN from '../public/locales/en.json';

type FallbackOptions = {
  lng?: string;
  postProcess?: readonly string[];
} & Record<string, unknown>;

const isCorruptedQuestionMarkTranslation = (value: string): boolean => {
  const normalized = value
    .replace(/\{\{[^}]+\}\}/g, '')
    .replace(/\$t\([^)]+\)/g, '')
    .replace(/<[^>]+>/g, '')
    .replace(/[A-Za-z0-9:/._\\()[\]{}<>,;'"`~!@#$%^&*\-+=|!? \n\r\t]/g, '');

  const withoutMarkup = value
    .replace(/\{\{[^}]+\}\}/g, '')
    .replace(/\$t\([^)]+\)/g, '')
    .replace(/<[^>]+>/g, '');

  const hasQuestionMarks = withoutMarkup.includes('?');
  const hasCjk = /[\u3400-\u9fff]/.test(withoutMarkup);

  return hasQuestionMarks && !hasCjk && normalized.length === 0;
};

const fallbackBadZhPostProcessor = {
  name: 'fallbackBadZh',
  type: 'postProcessor' as const,
  process: (value: string, key: string | string[], options: FallbackOptions): string => {
    const lng = options.lng ?? i18n.resolvedLanguage ?? i18n.language;

    if (!lng?.toLowerCase().startsWith('zh')) {
      return value;
    }

    if (!isCorruptedQuestionMarkTranslation(value)) {
      return value;
    }

    const normalizedKey = Array.isArray(key) ? key[0] : key;

    if (!normalizedKey) {
      return value;
    }

    return i18n.t(normalizedKey, {
      ...options,
      lng: 'en',
      postProcess: [],
      defaultValue: value,
    });
  },
};

if (import.meta.env.MODE === 'package') {
  i18n.use(initReactI18next).init({
    lng: 'en',
    resources: {
      en: { translation: translationEN },
    },
    debug: false,
    interpolation: {
      escapeValue: false,
    },
    returnNull: false,
  });
} else {
  i18n
    .use(Backend)
    .use(fallbackBadZhPostProcessor)
    // .use(
    //   new LanguageDetector(null, {
    //     lookupLocalStorage: `${LOCALSTORAGE_PREFIX}lng`,
    //   })
    // )
    .use(initReactI18next)
    .init({
      fallbackLng: 'en',
      debug: false,
      backend: {
        loadPath: `${window.location.origin}/locales/{{lng}}.json`,
      },
      interpolation: {
        escapeValue: false,
      },
      postProcess: ['fallbackBadZh'],
      returnNull: false,
    });
}

export default i18n;
