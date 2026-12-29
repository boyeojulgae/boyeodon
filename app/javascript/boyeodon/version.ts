// Boyeodon reports itself as "<mastodon version>+boyeodon.<boyeodon version>"
// so that apps and other servers keep treating it as the Mastodon release it
// is based on. This splits that string for display.
export interface BoyeodonVersion {
  boyeodon: string | null;
  mastodon: string;
}

export const parseBoyeodonVersion = (version: string): BoyeodonVersion => {
  const [mastodon = version, metadata = ''] = version.split('+', 2);
  const match =
    /^boyeodon\.(\d+\.\d+\.\d+(?:-[0-9A-Za-z-]+(?:\.[0-9A-Za-z-]+)*)?)/.exec(
      metadata,
    );

  return { boyeodon: match?.[1] ?? null, mastodon };
};

export const boyeodonVersionLabel = (version = ''): string => {
  const { boyeodon, mastodon } = parseBoyeodonVersion(version);

  return boyeodon
    ? `Boyeodon v${boyeodon} (Mastodon ${mastodon})`
    : `Boyeodon v${version}`;
};
