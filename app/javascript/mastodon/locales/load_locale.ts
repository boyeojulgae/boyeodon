import { Semaphore } from 'async-mutex';

import type { LocaleData } from './global_locale';
import { isLocaleLoaded, setLocale } from './global_locale';

const localeLoadingSemaphore = new Semaphore(1);

const localeFiles = import.meta.glob<{ default: LocaleData['messages'] }>([
  './*.json',
]);

// boyeodon: strings overridden for Boyeodon (e.g. "Mastodon" -> "Boyeodon"),
// kept out of the upstream locale files so that they never conflict
const boyeodonLocaleFiles = import.meta.glob<{
  default: LocaleData['messages'];
}>(['../../boyeodon/locales/*.json']);

export async function loadLocale() {
  // eslint-disable-next-line @typescript-eslint/prefer-nullish-coalescing -- we want to match empty strings
  const locale = document.querySelector<HTMLElement>('html')?.lang || 'en';

  // We use a Semaphore here so only one thing can try to load the locales at
  // the same time. If one tries to do it while its in progress, it will wait
  // for the initial load to finish before it is resumed (and will see that locale
  // data is already loaded)
  await localeLoadingSemaphore.runExclusive(async () => {
    // if the locale is already set, then do nothing
    if (isLocaleLoaded()) return;

    // If there is no locale file, then fallback to english
    const localeFile = Object.hasOwn(localeFiles, `./${locale}.json`)
      ? localeFiles[`./${locale}.json`]
      : localeFiles['./en.json'];

    if (!localeFile) throw new Error('Could not load the locale JSON file');

    const { default: localeData } = await localeFile();

    // boyeodon: apply the Boyeodon overrides on top of the upstream strings
    // (only for the language actually loaded, so other languages stay consistent)
    const loadedLocale = Object.hasOwn(localeFiles, `./${locale}.json`)
      ? locale
      : 'en';
    const overrideFile =
      boyeodonLocaleFiles[`../../boyeodon/locales/${loadedLocale}.json`];
    const overrides = overrideFile ? (await overrideFile()).default : {};

    setLocale({ messages: { ...localeData, ...overrides }, locale });
  });
}
