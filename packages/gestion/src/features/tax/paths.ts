export const taxPaths = {
  home: '/finances/fiscalite',
  statements: '/finances/fiscalite?vue=releves',
  summary: (id: string): string => `/finances/fiscalite/${encodeURIComponent(id)}`,
} as const;
