// boyeodon
import { render, screen } from '@/testing/rendering';

import { StatusReactions } from './reactions';

// The real component needs the Redux store to pick the emoji style
vi.mock('mastodon/components/emoji', () => ({
  Emoji: ({ code }: { code: string }) => code,
}));

describe('<StatusReactions />', () => {
  it('renders nothing without reactions', () => {
    const { container } = render(<StatusReactions />);
    expect(container.innerHTML).toBe('');

    const { container: empty } = render(<StatusReactions reactions={[]} />);
    expect(empty.innerHTML).toBe('');
  });

  it('renders each emoji with its count', () => {
    render(
      <StatusReactions
        reactions={[
          {
            name: 'blobcat',
            count: 3,
            url: 'https://misskey.example/emoji/blobcat.gif',
            static_url: 'https://misskey.example/emoji/blobcat.png',
          },
          { name: 'remote_only', count: 1 },
        ]}
      />,
    );

    expect(screen.getByAltText(':blobcat:')).toBeTruthy();
    expect(screen.getByText('3')).toBeTruthy();
    expect(screen.getByText(':remote_only:')).toBeTruthy();
    expect(screen.getAllByRole('listitem')).toHaveLength(2);
  });

  it('describes each reaction in a tooltip', () => {
    render(<StatusReactions reactions={[{ name: '👍', count: 2 }]} />);
    expect(screen.getByRole('listitem').getAttribute('title')).toBe('👍 2');
  });
});
