// boyeodon: emoji reactions (e.g. from Misskey) shown under a post, with their counts

import type { ApiStatusReactionJSON } from '@/mastodon/api_types/statuses';
import {
  ReactionEmoji,
  reactionKey,
} from '@/mastodon/components/reaction_emoji';

import classes from './reactions.module.scss';

export const StatusReactions: React.FC<{
  reactions?: ApiStatusReactionJSON[];
}> = ({ reactions }) => {
  if (!reactions || reactions.length === 0) return null;

  return (
    <ul className={classes.reactions}>
      {reactions.map((reaction) => (
        <li
          key={reactionKey(reaction)}
          className={classes.reaction}
          title={`${reaction.url ? `:${reaction.name}:` : reaction.name} ${reaction.count}`}
        >
          <span className={classes.emoji}>
            <ReactionEmoji reaction={reaction} />
          </span>
          <span className={classes.count}>{reaction.count}</span>
        </li>
      ))}
    </ul>
  );
};
