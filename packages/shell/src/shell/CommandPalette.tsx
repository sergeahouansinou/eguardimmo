'use client';

import { CornerDownLeft, FileText, Search } from 'lucide-react';
import { useEffect, useId, useRef, useState } from 'react';
import type { KeyboardEvent } from 'react';
import { Dialog, DialogContent, Icon, Kbd, cx } from '@eguardimmo/ui';
import type { DataSearch, PageResult, QuickAction } from '../config/types';
import { MIN_QUERY_LENGTH, useDataSearch } from './useDataSearch';
import type { DataSearchState } from './useDataSearch';

const MAX_RESULTS = 8;
const ALL = 'partout';
const PAGES = 'pages';
const BEST = 'meilleur';
const ACTIONS = 'actions';
const MAX_ACTIONS = 4;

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
  image?: string;
}

interface Section {
  id: string;
  label: string;
  entries: Entry[];
  chip?: { label: string; count: number };
}

export function filterActions(query: string, actions: QuickAction[]): QuickAction[] {
  const needle = normalizeSearchText(query);
  const matches = needle
    ? actions.filter((action) => [action.label, action.detail ?? '', ...(action.keywords ?? [])].some((text) => normalizeSearchText(text).includes(needle)))
    : actions;
  return matches.slice(0, MAX_ACTIONS);
}

function matchRank(label: string, needle: string): number {
  const text = normalizeSearchText(label);
  if (text === needle) return 4;
  if (text.startsWith(needle)) return 3;
  if (text.split(/[\s'’,.\-/]+/).some((word) => word.startsWith(needle))) return 2;
  return text.includes(needle) ? 1 : 0;
}

function sectionsOf(query: string, pages: PageResult[], state: DataSearchState, actions: QuickAction[]): Section[] {
  const data = state.status === 'done'
    ? state.outcome.groups.filter((group) => group.hits.length > 0).map((group) => ({
        id: group.id,
        label: group.label,
        chip: group.chip,
        entries: group.hits.map((hit) => ({ ...hit, key: `${group.id}:${hit.id}` })),
      }))
    : [];
  const contextual = state.status === 'done' ? (state.outcome.actions ?? []) : [];
  const actionEntries = [...contextual, ...filterActions(query, actions)]
    .slice(0, MAX_ACTIONS)
    .map((action) => ({ key: `action:${action.id}`, label: action.label, detail: action.detail, href: action.href }));
  const actionSections = actionEntries.length > 0 ? [{ id: ACTIONS, label: 'Actions rapides', entries: actionEntries }] : [];
  const pageEntries = filterPages(query, pages).map((page) => ({ key: `page:${page.href}`, label: page.label, href: page.href }));
  return [...data.slice(0, 1), ...actionSections, ...data.slice(1), ...(pageEntries.length > 0 ? [{ id: PAGES, label: 'Pages', entries: pageEntries }] : [])];
}

function bestSection(query: string, sections: Section[]): Section | null {
  const needle = normalizeSearchText(query);
  if (needle.length < MIN_QUERY_LENGTH) return null;
  let best: { entry: Entry; rank: number } | null = null;
  for (const section of sections) {
    if (section.id === PAGES || section.id === ACTIONS) continue;
    for (const entry of section.entries) {
      const rank = matchRank(entry.label, needle);
      if (rank > 0 && (best === null || rank > best.rank)) best = { entry, rank };
    }
  }
  return best === null ? null : { id: BEST, label: 'Meilleur résultat', entries: [{ ...best.entry, key: `${BEST}:${best.entry.key}` }] };
}

function promoted(sections: Section[], best: Section): Section[] {
  const key = best.entries[0]?.key.slice(BEST.length + 1);
  const rest = sections
    .map((section) => ({ ...section, entries: section.entries.filter((entry) => entry.key !== key) }))
    .filter((section) => section.entries.length > 0);
  const actions = rest.filter((section) => section.id === ACTIONS);
  const others = rest.filter((section) => section.id !== ACTIONS);
  const lead = others[0] && others[0].id !== PAGES ? 1 : 0;
  return [best, ...others.slice(0, lead), ...actions, ...others.slice(lead)];
}

function Highlighted({ text, query }: { text: string; query: string }) {
  const needle = normalizeSearchText(query);
  if (needle.length < MIN_QUERY_LENGTH) return text;
  // La normalisation change la longueur du texte : chaque caractère normalisé garde sa position d'origine.
  let plain = '';
  const origin: number[] = [];
  let offset = 0;
  for (const char of text) {
    for (const part of char.normalize('NFD').replace(/\p{Diacritic}/gu, '').toLowerCase()) {
      plain += part;
      origin.push(offset);
    }
    offset += char.length;
  }
  const start = plain.indexOf(needle);
  if (start === -1) return text;
  const from = origin[start] ?? 0;
  const to = origin[start + needle.length] ?? text.length;
  return (
    <>
      {text.slice(0, from)}
      <mark className="rounded-sm bg-warning text-warning-fg">{text.slice(from, to)}</mark>
      {text.slice(to)}
    </>
  );
}

function useSummary(search: DataSearch | undefined): string | null {
  const [summary, setSummary] = useState<string | null>(null);
  useEffect(() => {
    let live = true;
    search?.summary?.().then(
      (text) => { if (live) setSummary(text); },
      () => { if (live) setSummary(null); },
    );
    return () => { live = false; };
  }, [search]);
  return summary;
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
  scope?: { id: string; label: string } | undefined;
}

export function CommandPalette({ pages, placeholder, note, open, onOpenChange, onNavigate, search, scope }: CommandPaletteProps) {
  return (
    <Dialog open={open} onOpenChange={onOpenChange}>
      <DialogContent title="Recherche" hideTitle placement="top">
        {open ? (
          <PaletteBody
            pages={pages}
            placeholder={placeholder}
            note={note}
            search={search}
            scope={scope}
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
  scope?: { id: string; label: string } | undefined;
}

function PaletteBody({ pages, placeholder, note, search, onNavigate, scope }: PaletteBodyProps) {
  const listId = useId();
  const inputRef = useRef<HTMLInputElement>(null);
  const [query, setQuery] = useState('');
  const initialCategory = scope?.id ?? ALL;
  const [category, setCategory] = useState(initialCategory);
  const [active, setActive] = useState(0);
  const chipsRef = useRef<HTMLDivElement>(null);
  const state = useDataSearch(search, query);
  const summary = useSummary(search);
  const categories = sectionsOf(query, pages, state, search?.quickActions ?? []);
  const best = category === ALL ? bestSection(query, categories) : null;
  const visible = category === ALL ? (best ? promoted(categories, best) : categories) : categories.filter((section) => section.id === category);
  const entries = visible.flatMap((section) => section.entries);
  const listed = categories.map((section) => ({ id: section.id, label: section.chip?.label ?? section.label, count: section.chip?.count ?? section.entries.length }));
  const missingScope = scope !== undefined && listed.every((chip) => chip.id !== scope.id) ? [{ ...scope, count: 0 }] : [];
  const chips = [{ id: ALL, label: 'Partout', count: entries.length }, ...missingScope, ...listed];
  const current = entries[Math.min(active, entries.length - 1)];
  const optionId = (entry: Entry) => `${listId}-${entry.key}`;
  const status = statusText(query, state);
  const showCategories = search !== undefined && (categories.length > 1 || scope !== undefined);

  useEffect(() => {
    const pressed = chipsRef.current?.querySelector('[aria-pressed="true"]');
    if (pressed && typeof pressed.scrollIntoView === 'function') pressed.scrollIntoView({ block: 'nearest', inline: 'nearest' });
  }, [category]);

  const onKeyDown = (event: KeyboardEvent<HTMLInputElement>) => {
    if (event.key === 'ArrowDown' || event.key === 'ArrowUp') {
      event.preventDefault();
      if (entries.length === 0) return;
      const step = event.key === 'ArrowDown' ? 1 : -1;
      setActive((index) => (index + step + entries.length) % entries.length);
    }
    if (event.key === 'Tab' && showCategories) {
      event.preventDefault();
      const index = chips.findIndex((chip) => chip.id === category);
      setCategory(chips[(index + (event.shiftKey ? -1 : 1) + chips.length) % chips.length]?.id ?? ALL);
      setActive(0);
    }
    if (event.key === 'Enter' && current) {
      event.preventDefault();
      onNavigate(current.href);
    }
  };

  const awaited = category === scope?.id && query.trim().length < MIN_QUERY_LENGTH ? scope : undefined;
  const empty = search === undefined
    ? `Aucune page ne correspond à « ${query} ».`
    : awaited
      ? `Saisissez au moins ${String(MIN_QUERY_LENGTH)} caractères pour chercher dans ${awaited.label}.`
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
            setCategory(initialCategory);
            setActive(0);
          }}
          onKeyDown={onKeyDown}
          className="h-12 min-w-0 flex-1 bg-transparent text-body text-fg outline-none placeholder:text-fg-placeholder"
        />
        <span aria-hidden="true" className="hidden sm:inline-flex"><Kbd>⌘K</Kbd></span>
      </div>
      {showCategories ? (
        <div ref={chipsRef} role="group" aria-label="Catégories" className="flex gap-1 overflow-x-auto border-b border-line px-3 py-2">
          {chips.map((chip) => (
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
                  {entry.image ? <img src={entry.image} alt="" className="h-8 w-10 shrink-0 rounded-sm object-cover" /> : null}
                  <span className="flex min-w-0 flex-1 flex-col">
                    <span className="truncate"><Highlighted text={entry.label} query={query} /></span>
                    {entry.detail ? <span className="truncate text-caption text-fg-subtle">{entry.detail}</span> : null}
                  </span>
                  {entry.meta ? <span className="shrink-0 text-body tabular-nums text-fg">{entry.meta}</span> : null}
                  {section.id === BEST ? <Kbd>Entrée</Kbd> : entry === current ? <Icon icon={CornerDownLeft} size={14} className="text-fg-subtle" /> : null}
                </div>
              ))}
            </div>
          ))
        )}
      </div>
      <div className="hidden flex-wrap items-center gap-x-4 gap-y-1 border-t border-line px-4 py-2 text-caption text-fg-subtle sm:flex">
        <span className="flex items-center gap-1"><Kbd>↑</Kbd><Kbd>↓</Kbd>naviguer</span>
        <span className="flex items-center gap-1"><Kbd>Entrée</Kbd>ouvrir</span>
        {showCategories ? <span className="flex items-center gap-1"><Kbd>Tab</Kbd>changer de catégorie</span> : null}
        <span className="flex items-center gap-1"><Kbd>Échap</Kbd>fermer</span>
      </div>
      <p className="border-t border-line px-4 py-2 text-caption text-fg-subtle">
        {summary ?? note}
      </p>
    </div>
  );
}
