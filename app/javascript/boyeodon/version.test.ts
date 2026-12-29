import { boyeodonVersionLabel, parseBoyeodonVersion } from './version';

describe('parseBoyeodonVersion', () => {
  it('splits the Mastodon and Boyeodon versions', () => {
    expect(parseBoyeodonVersion('5.0.0+boyeodon.1.0.0')).toEqual({
      boyeodon: '1.0.0',
      mastodon: '5.0.0',
    });
  });

  it('keeps extra build metadata out of the Boyeodon version', () => {
    expect(parseBoyeodonVersion('5.0.0+boyeodon.1.2.3.abc123')).toEqual({
      boyeodon: '1.2.3',
      mastodon: '5.0.0',
    });
  });

  it('returns no Boyeodon version for a plain Mastodon version', () => {
    expect(parseBoyeodonVersion('5.0.0')).toEqual({
      boyeodon: null,
      mastodon: '5.0.0',
    });
  });
});

describe('boyeodonVersionLabel', () => {
  it('shows both versions', () => {
    expect(boyeodonVersionLabel('5.0.0+boyeodon.1.0.0')).toBe(
      'Boyeodon v1.0.0 (Mastodon 5.0.0)',
    );
  });

  it('falls back to the raw version', () => {
    expect(boyeodonVersionLabel('5.0.0+boyeodon')).toBe(
      'Boyeodon v5.0.0+boyeodon',
    );
  });
});
