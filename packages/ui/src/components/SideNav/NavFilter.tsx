'use client';

import { Search, X } from 'lucide-react';
import { useEffect, useRef } from 'react';
import type { KeyboardEvent } from 'react';
import { cx } from '../../lib/cx';
import { Icon } from '../Icon/Icon';
import { IconButton } from '../IconButton/IconButton';
import { Kbd } from '../Kbd/Kbd';
import type { IndexedLink } from './navIndex';
import type { LinkComponent } from './types';

const isEditable = (target: EventTarget | null): boolean =>
  target instanceof HTMLElement && (target.isContentEditable || ['INPUT', 'TEXTAREA', 'SELECT'].includes(target.tagName));

export function NavFilter({ query, onQueryChange }: { query: string; onQueryChange: (query: string) => void }) {
  const input = useRef<HTMLInputElement>(null);

  useEffect(() => {
    const onKeyDown = (event: globalThis.KeyboardEvent) => {
      if (event.key !== '/' || event.metaKey || event.ctrlKey || event.altKey || isEditable(event.target)) return;
      event.preventDefault();
      input.current?.focus();
    };
    document.addEventListener('keydown', onKeyDown);
    return () => { document.removeEventListener('keydown', onKeyDown); };
  }, []);

  const onKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'Escape' && query !== '') {
      event.preventDefault();
      onQueryChange('');
    }
    if (event.key === 'Enter') {
      const first = event.currentTarget.closest('nav')?.querySelector<HTMLAnchorElement>('[data-nav-result] a');
      if (first) {
        event.preventDefault();
        first.click();
        onQueryChange('');
      }
    }
  };

  return (
    <div className="relative flex h-8 items-center gap-2 rounded-md bg-nav-fg/10 pr-1 pl-2.5 text-nav-muted focus-within:outline-2 focus-within:outline-offset-1 focus-within:outline-nav-active">
      <Icon icon={Search} size={14} className="shrink-0" />
      <input
        ref={input}
        type="search"
        value={query}
        onChange={(event) => { onQueryChange(event.target.value); }}
        onKeyDown={onKeyDown}
        aria-label="Aller à un menu"
        placeholder="Aller à un menu…"
        className="min-w-0 flex-1 bg-transparent text-[13px] leading-5 text-nav-fg outline-none placeholder:text-nav-muted [&::-webkit-search-cancel-button]:hidden"
      />
      {query === '' ? (
        <Kbd aria-hidden="true" className="border-nav-fg/20 text-nav-muted">/</Kbd>
      ) : (
        <IconButton variant="nav" size="xs" icon={X} label="Effacer le filtre du menu" onClick={() => { onQueryChange(''); }} />
      )}
    </div>
  );
}

export function NavResults({ results, currentPath, Link, onPick }: { results: IndexedLink[]; currentPath: string; Link: LinkComponent; onPick: () => void }) {
  if (results.length === 0) {
    return <p role="status" className="px-2.5 py-1 text-[13px] leading-5 text-nav-muted">Aucun menu ne correspond.</p>;
  }
  return (
    <ul aria-label="Menus trouvés" data-nav-result="" className="flex flex-col gap-0.5">
      {results.map(({ link, icon, context }) => {
        const active = link.href === currentPath;
        return (
          <li key={link.id}>
            <Link
              href={link.href}
              onClick={onPick}
              aria-current={active ? 'page' : undefined}
              className={cx(
                'flex min-h-[34px] w-full items-center gap-2.5 rounded-md px-2.5 py-1 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-nav-active',
                active ? 'bg-nav-active-bg text-nav-active' : 'text-nav-fg hover:bg-nav-fg/10',
              )}
            >
              <Icon icon={icon} className="size-[18px] shrink-0 text-nav-muted" />
              <span className="flex min-w-0 flex-col">
                <span className="truncate text-body-strong">{link.label}</span>
                {context ? <span className="truncate text-[11px] leading-4 text-nav-muted">{context}</span> : null}
              </span>
            </Link>
          </li>
        );
      })}
    </ul>
  );
}
