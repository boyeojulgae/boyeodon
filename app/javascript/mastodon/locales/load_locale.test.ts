// boyeodon
import jaBoyeodon from '../../boyeodon/locales/ja.json';

describe('loadLocale', () => {
  beforeEach(() => {
    vi.resetModules();
  });

  async function load(lang: string) {
    document.documentElement.lang = lang;
    // Fresh modules so that the locale is loaded again for each test
    const { loadLocale: freshLoadLocale } = await import('./load_locale');
    const { getLocale: freshGetLocale } = await import('./global_locale');
    await freshLoadLocale();
    return freshGetLocale();
  }

  it('applies the Boyeodon overrides on top of the upstream strings', async () => {
    const { messages } = await load('ja');

    expect(messages['ui.beforeunload']).toBe(jaBoyeodon['ui.beforeunload']);
    expect(messages['ui.beforeunload']).toContain('Boyeodon');
    // untouched strings still come from the upstream file
    expect(messages['notification.reblog']).toContain('ブースト');
  });

  it('does not mix English overrides into languages without overrides', async () => {
    const { messages } = await load('fr');

    expect(messages['ui.beforeunload']).not.toContain('Boyeodon');
  });
});
