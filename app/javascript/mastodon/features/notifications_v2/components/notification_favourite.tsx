import { defineMessages, FormattedMessage } from 'react-intl';

import { Link } from 'react-router-dom';

import { StatusLikeActiveIcon } from '@/mastodon/components/status/icons';
import type { NotificationGroupFavourite } from 'mastodon/models/notification_group';
import { useAppSelector } from 'mastodon/store';

import { FavouriteReactions, reactionsToDisplay } from './favourite_reactions';
import type { LabelRenderer } from './notification_group_with_status';
import { NotificationGroupWithStatus } from './notification_group_with_status';

const messages = defineMessages({
  like: {
    id: 'notification.like',
    defaultMessage: '{name} liked your post',
  },
  likeByMultiple: {
    id: 'notification.like.name_and_others_with_link',
    defaultMessage:
      '{name} and <a>{count, plural, one {# other} other {# others}}</a> liked your post',
  },
  messageLike: {
    id: 'notification.like_message',
    defaultMessage: '{name} liked your message',
  },
  messageLikeByMultiple: {
    id: 'notification.like_message.name_and_others_with_link',
    defaultMessage:
      '{name} and <a>{count, plural, one {# other} other {# others}}</a> liked your message',
  },
  // boyeodon
  reaction: {
    id: 'notification.reaction',
    defaultMessage: '{name} reacted to your post',
  },
  reactionByMultiple: {
    id: 'notification.reaction.name_and_others_with_link',
    defaultMessage:
      '{name} and <a>{count, plural, one {# other} other {# others}}</a> reacted to your post',
  },
});

// boyeodon: label used when at least one account reacted with an emoji
const reactionLabelRenderer: LabelRenderer = (
  displayedName,
  total,
  seeMoreHref,
) => {
  if (total === 1)
    return (
      <FormattedMessage
        {...messages.reaction}
        values={{ name: displayedName }}
      />
    );

  return (
    <FormattedMessage
      {...messages.reactionByMultiple}
      values={{
        name: displayedName,
        count: total - 1,
        a: (chunks) =>
          seeMoreHref ? <Link to={seeMoreHref}>{chunks}</Link> : chunks,
      }}
    />
  );
};

const labelRenderer: LabelRenderer = (displayedName, total, seeMoreHref) => {
  if (total === 1)
    return (
      <FormattedMessage {...messages.like} values={{ name: displayedName }} />
    );

  return (
    <FormattedMessage
      {...messages.likeByMultiple}
      values={{
        name: displayedName,
        count: total - 1,
        a: (chunks) =>
          seeMoreHref ? <Link to={seeMoreHref}>{chunks}</Link> : chunks,
      }}
    />
  );
};

const privateLabelRenderer: LabelRenderer = (
  displayedName,
  total,
  seeMoreHref,
) => {
  if (total === 1)
    return (
      <FormattedMessage
        {...messages.messageLike}
        values={{ name: displayedName }}
      />
    );

  return (
    <FormattedMessage
      {...messages.messageLikeByMultiple}
      values={{
        name: displayedName,
        count: total - 1,
        a: (chunks) =>
          seeMoreHref ? <Link to={seeMoreHref}>{chunks}</Link> : chunks,
      }}
    />
  );
};

export const NotificationFavourite: React.FC<{
  notification: NotificationGroupFavourite;
  unread: boolean;
}> = ({ notification, unread }) => {
  const { statusId } = notification;
  const statusAccount = useAppSelector(
    (state) =>
      state.accounts.get(state.statuses.getIn([statusId, 'account']) as string)
        ?.acct,
  );

  const isPrivateMention = useAppSelector(
    (state) => state.statuses.getIn([statusId, 'visibility']) === 'direct',
  );

  // boyeodon: emoji reactions (e.g. from Misskey)
  const reactions = reactionsToDisplay(
    notification.sampleAccountIds,
    notification.reactions,
  );
  const baseLabelRenderer = isPrivateMention
    ? privateLabelRenderer
    : reactions.length > 0
      ? reactionLabelRenderer
      : labelRenderer;
  const withReactions: LabelRenderer = (displayedName, total, seeMoreHref) => (
    <>
      {baseLabelRenderer(displayedName, total, seeMoreHref)}
      <FavouriteReactions items={reactions} />
    </>
  );

  return (
    <NotificationGroupWithStatus
      type='favourite'
      icon={StatusLikeActiveIcon}
      iconId='star'
      accountIds={notification.sampleAccountIds}
      statusId={notification.statusId}
      timestamp={notification.latest_page_notification_at}
      count={notification.notifications_count}
      labelRenderer={reactions.length > 0 ? withReactions : baseLabelRenderer}
      labelSeeMoreHref={
        statusAccount ? `/@${statusAccount}/${statusId}/favourites` : undefined
      }
      unread={unread}
    />
  );
};
