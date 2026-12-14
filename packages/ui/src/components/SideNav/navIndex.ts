import type { LucideIcon } from 'lucide-react';
import { fold } from '../../lib/fold';
import type { NavEntry, NavLink, NavSection } from './types';

export interface IndexedLink {
  link: NavLink;
  icon: LucideIcon;
  context: string;
}

export function indexLinks(sections: NavSection[], footer: NavEntry[] = []): IndexedLink[] {
  const groups = [...sections.map((section) => ({ label: section.headless ? '' : section.label, entries: section.entries })), { label: '', entries: footer }];
  return groups.flatMap(({ label, entries }) =>
    entries.flatMap((entry) =>
      entry.children?.length
        ? entry.children.map((child) => ({ link: child, icon: child.icon ?? entry.icon, context: label ? `${label} · ${entry.label}` : entry.label }))
        : [{ link: entry, icon: entry.icon, context: label }],
    ),
  );
}

export function pinnedEntries(index: IndexedLink[], ids: readonly string[]): NavEntry[] {
  return ids.flatMap((id) => {
    const found = index.find((candidate) => candidate.link.id === id);
    return found ? [{ ...found.link, icon: found.icon, count: undefined, children: undefined }] : [];
  });
}

export function matchLinks(index: IndexedLink[], query: string): IndexedLink[] {
  const needle = fold(query.trim());
  if (needle === '') return [];
  return index.filter((candidate) => fold(`${candidate.link.label} ${candidate.context}`).includes(needle));
}
