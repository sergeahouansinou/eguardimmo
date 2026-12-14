'use client';

export interface LibrarySection {
  id: string;
  label: string;
}

export const LIBRARY_SECTIONS: readonly LibrarySection[] = [
  { id: 'library-file', label: 'Fichier' },
  { id: 'library-subject', label: 'Rattachement' },
  { id: 'library-keep', label: 'Conservation' },
  { id: 'library-share', label: 'Partage' },
];

export function LibrarySectionNav() {
  return (
    <nav aria-label="Sections du formulaire" className="flex min-w-0 flex-wrap items-center gap-x-2 gap-y-1">
      <span className="text-caption text-fg-subtle">Aller à</span>
      <ul className="flex min-w-0 flex-wrap gap-1">
        {LIBRARY_SECTIONS.map((section) => (
          <li key={section.id} className="min-w-0">
            <button
              type="button"
              onClick={() => { document.getElementById(section.id)?.scrollIntoView({ block: 'start' }); }}
              className="inline-flex h-7 max-w-full cursor-pointer items-center rounded-full border border-line bg-surface px-2.5 text-caption font-medium text-fg-muted hover:bg-muted focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus"
            >
              <span className="truncate">{section.label}</span>
            </button>
          </li>
        ))}
      </ul>
    </nav>
  );
}
