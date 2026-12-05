// boyeodon
import { render, screen } from '@/testing/rendering';
import type { ApiFavouriteReactionJSON } from 'mastodon/api_types/notifications';

import { FavouriteReactions, reactionsToDisplay } from './favourite_reactions';

const blobcat: ApiFavouriteReactionJSON = {
  account_id: '1',
  name: 'blobcat',
  url: 'https://misskey.example/emoji/blobcat.gif',
  static_url: 'https://misskey.example/emoji/blobcat.png',
};
const thumbsUp: ApiFavouriteReactionJSON = { account_id: '2', name: '👍' };

describe('reactionsToDisplay', () => {
  it('returns nothing when there are no reactions', () => {
    expect(reactionsToDisplay(['1', '2'], undefined)).toEqual([]);
    expect(reactionsToDisplay(['1', '2'], [])).toEqual([]);
  });

  it('follows the order of the accounts', () => {
    expect(reactionsToDisplay(['2', '1'], [blobcat, thumbsUp])).toEqual([
      thumbsUp,
      blobcat,
    ]);
  });

  it('removes duplicate emoji', () => {
    const otherBlobcat = { ...blobcat, account_id: '3' };
    expect(
      reactionsToDisplay(['1', '3', '2'], [blobcat, otherBlobcat, thumbsUp]),
    ).toEqual([blobcat, thumbsUp]);
  });

  it('shows plain favourites once, as null', () => {
    expect(reactionsToDisplay(['1', '4', '5'], [blobcat])).toEqual([
      blobcat,
      null,
    ]);
  });
});

describe('<FavouriteReactions />', () => {
  it('renders nothing without items', () => {
    const { container } = render(<FavouriteReactions items={[]} />);
    expect(container.innerHTML).toBe('');
  });

  it('renders custom emoji as images', () => {
    render(<FavouriteReactions items={[blobcat]} />);
    const img = screen.getByAltText(':blobcat:');
    expect(img.getAttribute('src')).toMatch(/blobcat\.(gif|png)$/);
  });

  it('renders a shortcode when the custom emoji has no image', () => {
    render(
      <FavouriteReactions items={[{ account_id: '1', name: 'remote_only' }]} />,
    );
    expect(screen.getByText(':remote_only:')).toBeTruthy();
  });

  it('renders a star for plain favourites', () => {
    render(<FavouriteReactions items={[null]} />);
    expect(screen.getByText('⭐')).toBeTruthy();
  });
});
