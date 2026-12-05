// boyeodon: renders one emoji reaction (Unicode or custom) received from e.g. Misskey

import { Emoji } from 'mastodon/components/emoji';
import { autoPlayGif } from 'mastodon/initial_state';

export interface ReactionEmojiData {
  name: string;
  url?: string;
  static_url?: string;
}

export const ReactionEmoji: React.FC<{ reaction: ReactionEmojiData }> = ({
  reaction,
}) => {
  const shortcode = `:${reaction.name}:`;

  if (reaction.url) {
    return (
      <img
        className='emojione custom-emoji'
        src={autoPlayGif ? reaction.url : (reaction.static_url ?? reaction.url)}
        alt={shortcode}
        title={shortcode}
      />
    );
  }

  // Custom emoji whose image we don't have (e.g. from a third-party server)
  if (/^[a-zA-Z0-9_]+$/.test(reaction.name)) return shortcode;

  return <Emoji code={reaction.name} />;
};

/** Stable key for a reaction, keeping custom and Unicode emoji apart */
export const reactionKey = (reaction: ReactionEmojiData) =>
  `${reaction.url ? 'custom:' : ''}${reaction.name}`;
