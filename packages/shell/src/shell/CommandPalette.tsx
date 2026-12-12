'use client';

import { CornerDownLeft, FileText, Search } from 'lucide-react';
import { useId, useRef, useState } from 'react';
import type { KeyboardEvent } from 'react';
import { Dialog, DialogContent, Icon, Kbd, cx } from '@eguardimmo/ui';
import type { DataSearch, PageResult } from '../config/types';
import { MIN_QUERY_LENGTH, useDataSearch } from './useDataSearch';
import type { DataSearchState } from './useDataSearch';

const MAX_RESULTS = 8;
const ALL = 'partout';
const PAGES = 'pages';

export const normalizeSearchText = (text: string): string =>
  text.normalize('NFD').replace(/\p{Diacritic}/gu, '').toLowerCase().trim();

export function filterPages(query: string, pages: PageResult[]): PageResult[] {
  const needle = normalizeSearchText(query);
  const matches = needle ? pages.filter((page) => normalizeSearchText(page.label).includes(needle)) : pages;
  return matches.slice(0, MAX_RESULTS);
}

interface Entry {
  key: string;
  label: string;
  detail?: string;
  meta?: string;
  href: string;
}

interface Section {
  id: string;
  label: string;
  entries: Entry[];
}

function sectionsOf(query: string, pages: PageResult[], state: DataSearchState): Section[] {
  const data = state.status === 'done'
    ? state.outcome.groups.filter((group) => group.hits.length > 0).map((group) => ({
        id: group.id,
        label: group.label,
        entries: group.hits.map((hit) => ({ ...hit, key: `${group.id}:${hit.id}` })),
      }))
    : [];
  const pageEntries = filterPages(query, pages).map((page) => ({ key: `page:${page.href}`, label: page.label, href: page.href }));
  return [...data, ...(pageEntries.length > 0 ? [{ id: PAGES, label: 'Pages', entries: pageEntries }] : [])];
}

function statusText(query: string, state: DataSearchState): string | null {
  if (state.status === 'loading') return 'Recherche dans les données…';
  if (state.status === 'error') return 'La recherche dans les données a échoué : seules les pages sont proposées.';
  if (state.status === 'done' && state.outcome.failed.length > 0) return `Recherche indisponible pour : ${state.outcome.failed.join(', ')}.`;
  if (state.status === 'idle' && query.trim().length > 0 && query.trim().length < MIN_QUERY_LENGTH) return `Saisissez au moins ${String(MIN_QUERY_LENGTH)} caractères pour chercher dans les données.`;
  return null;
}

export interface CommandPaletteProps {
  pages: PageResult[];
  placeholder: string;
  note: string;
  open: boolean;
  onOpenChange: (open: boolean) => void;
  onNavigate: (href: string) => void;
  search?: DataSearch;
}

export function CommandPalette({ pages, placeholder, note, open, onOpenChange, onNavigate, search }: CommandPaletteProps) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent title="Recherche" hideTitle placement="top">
        {open ? (
          <PaletteBody
            pages={pages}
            placeholder={placeholder}
            note={note}
            search={search}
            onNavigate={(href) => {
              onOpenChange(false);
              onNavigate(href);
            }}
          />
        ) : null}
      </DialogContent>
    </Dialog>
  );
}

interface PaletteBodyProps {
  pages: PageResult[];
  placeholder: string;
  note: string;
  search?: DataSearch;
  onNavigate: (href: string) => void;
}

function PaletteBody({ pages, placeholder, note, search, onNavigate }: PaletteBodyProps) {
  const listId = useId();
  const inputRef = useRef<HTMLInputElement>(null);
  const [query, setQuery] = useState('');
  const [category, setCategory] = useState(ALL);
  const [active, setActive] = useState(0);
  const state = useDataSearch(search, query);
  const sections = sectionsOf(query, pages, state);
  const visible = category === ALL ? sections : sections.filter((section) => section.id === category);
  const entries = visible.flatMap((section) => section.entries);
  const current = entries[Math.min(active, entries.length - 1)];
  const optionId = (entry: Entry) => `${listId}-${entry.key}`;
  const status = statusText(query, state);
  const showCategories = search !== undefined && sections.length > 1;

  const onKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      if (entries.length === 0) return;
      const step = event.key === 'ArrowDown' ? 1 : -1;
      setActive((index) => (index + step + entries.length) % entries.length);
    }
    if (event.key === 'Enter' && current) {
      event.preventDefault();
      onNavigate(current.href);
    }
  };

  const empty = search === undefined
    ? `Aucune page ne correspond à « ${query} ».`
    : state.status === 'loading' ? null : `Aucun résultat pour « ${query} ».`;

  return (
    <div className="flex flex-col">
      <div className="flex items-center gap-2 border-b border-line px-4">
        <Icon icon={Search} className="text-fg-subtle" />
        <input
          ref={inputRef}
          data-autofocus
          type="search"
          role="combobox"
          aria-label={search === undefined ? 'Rechercher une page' : 'Rechercher dans l’espace'}
          aria-expanded={entries.length > 0}
          aria-controls={listId}
          aria-autocomplete="list"
          aria-activedescendant={current ? optionId(current) : undefined}
          placeholder={placeholder}
          value={query}
          onChange={(event) => {
            setQuery(event.target.value);
            setCategory(ALL);
            setActive(0);
          }}
          onKeyDown={onKeyDown}
          className="h-12 min-w-0 flex-1 bg-transparent text-body text-fg outline-none placeholder:text-fg-placeholder"
        />
        <Kbd>Échap</Kbd>
      </div>
      {showCategories ? (
        <div role="group" aria-label="Catégories" className="flex gap-1 overflow-x-auto border-b border-line px-3 py-2">
          {[{ id: ALL, label: 'Partout', count: entries.length }, ...sections.map((section) => ({ id: section.id, label: section.label, count: section.entries.length }))].map((chip) => (
            <button
              key={chip.id}
              type="button"
              aria-pressed={category === chip.id}
              onClick={() => {
                setCategory(chip.id);
                setActive(0);
                inputRef.current?.focus();
              }}
              className={cx(
                'flex h-7 shrink-0 items-center gap-1 rounded-full border px-2.5 text-caption',
                category === chip.id ? 'border-action bg-action-subtle text-action-on-subtle' : 'border-line text-fg-subtle hover:bg-muted',
              )}
            >
              {chip.label}
              {chip.id === ALL ? null : <span className="tabular-nums">{chip.count}</span>}
            </button>
          ))}
        </div>
      ) : null}
      <p aria-live="polite" className={cx('px-4 text-caption text-fg-subtle', status ? 'pt-2' : 'sr-only')}>
        {status}
      </p>
      <div id={listId} role="listbox" aria-label="Résultats" className="flex max-h-[360px] flex-col overflow-y-auto p-1">
        {entries.length === 0 ? (
          empty === null ? null : <p className="px-3 py-6 text-center text-body text-fg-subtle">{empty}</p>
        ) : (
          visible.map((section) => (
            <div key={section.id} role="group" aria-label={section.label} className="flex flex-col">
              {search === undefined ? null : <p aria-hidden="true" className="px-2 pt-2 pb-1 text-caption text-fg-subtle">{section.label}</p>}
              {section.entries.map((entry) => (
                <div
                  key={entry.key}
                  id={optionId(entry)}
                  role="option"
                  tabIndex={-1}
                  aria-selected={entry === current}
                  onMouseMove={() => { setActive(entries.indexOf(entry)); }}
                  onMouseDown={(event) => {
                    event.preventDefault();
                    onNavigate(entry.href);
                  }}
                  className={cx(
                    'flex min-h-9 cursor-pointer items-center gap-2 rounded-sm px-2 py-1 text-body text-fg',
                    entry === current && 'bg-muted',
                  )}
                >
                  {section.id === PAGES ? <Icon icon={FileText} className="text-fg-subtle" /> : null}
                  <span className="flex min-w-0 flex-1 flex-col">
                    <span className="truncate">{entry.label}</span>
                    {entry.detail ? <span className="truncate text-caption text-fg-subtle">{entry.detail}</span> : null}
                  </span>
                  {entry.meta ? <span className="shrink-0 text-body tabular-nums text-fg">{entry.meta}</span> : null}
                  {entry === current ? <Icon icon={CornerDownLeft} size={14} className="text-fg-subtle" /> : null}
                </div>
              ))}
            </div>
          ))
        )}
      </div>
      <p className="border-t border-line px-4 py-2 text-caption text-fg-subtle">
        {note}
      </p>
    </div>
  );
}
