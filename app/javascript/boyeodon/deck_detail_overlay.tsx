import { useEffect } from 'react';

import { useHistory } from 'react-router-dom';

import classes from './deck_detail_overlay.module.scss';

const isTyping = (target: EventTarget | null) =>
  target instanceof HTMLElement &&
  (target.isContentEditable ||
    ['INPUT', 'TEXTAREA', 'SELECT'].includes(target.tagName));

// In the advanced (multi-column) UI, Mastodon puts the page you open (a post,
// a profile, settings...) in an extra column on the right and scrolls the
// whole deck sideways to show it. Boyeodon instead lays it over the right
// edge of the deck, so the pinned columns never move. Escape closes it.
export const DeckDetailOverlay: React.FC<{ children: React.ReactNode }> = ({
  children,
}) => {
  const history = useHistory();

  useEffect(() => {
    const handleKeyDown = (event: KeyboardEvent) => {
      if (
        event.key !== 'Escape' ||
        event.defaultPrevented ||
        isTyping(event.target) ||
        document.querySelector('.modal-root__modal')
      ) {
        return;
      }

      history.goBack();
    };

    window.addEventListener('keydown', handleKeyDown);

    return () => {
      window.removeEventListener('keydown', handleKeyDown);
    };
  }, [history]);

  return <div className={classes.overlay}>{children}</div>;
};
