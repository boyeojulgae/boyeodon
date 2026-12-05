// boyeodon: shows the emoji reactions (e.g. from Misskey) attached to favourites

import type { ApiFavouriteReactionJSON } from 'mastodon/api_types/notifications';
import { ReactionEmoji, reactionKey } from 'mastodon/components/reaction_emoji';

import classes from './favourite_reactions.module.scss';

const PLAIN_FAVOURITE = '⭐';

/**
 * Returns the reactions to display for a group, in the order of the displayed
 * accounts, without duplicates. Accounts that only favourited the post (no
 * emoji) are shown as a star, so that mixed groups still make sense.
 */
export function reactionsToDisplay(
  accountIds: string[],
  reactions: ApiFavouriteReactionJSON[] | undefined,
): (ApiFavouriteReactionJSON | null)[] {
  if (!reactions || reactions.length === 0) return [];

  const seen = new Set<string>();
  const result: (ApiFavouriteReactionJSON | null)[] = [];

  for (const accountId of accountIds) {
    const reaction = reactions.find((r) => r.account_id === accountId) ?? null;
    const key = reaction ? reactionKey(reaction) : '';

    if (seen.has(key)) continue;
    seen.add(key);
    result.push(reaction);
  }

  return result;
}

export const FavouriteReactions: React.FC<{
  items: (ApiFavouriteReactionJSON | null)[];
}> = ({ items }) => {
  if (items.length === 0) return null;

  return (
    <span className={classes.reactions}>
      {items.map((reaction) =>
        reaction ? (
          <span key={reactionKey(reaction)} className={classes.reaction}>
            <ReactionEmoji reaction={reaction} />
          </span>
        ) : (
          <span key='' className={classes.reaction}>
            {PLAIN_FAVOURITE}
          </span>
        ),
      )}
    </span>
  );
};
