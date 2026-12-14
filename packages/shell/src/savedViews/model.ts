import { z } from 'zod';

export type SavedViewScreen =
  | 'annonces' | 'assurances' | 'balance-agee' | 'banque' | 'baux' | 'biens' | 'campagnes' | 'charges' | 'comptes-rendus'
  | 'conges' | 'contacts' | 'depenses' | 'documents' | 'ecritures' | 'encaissements' | 'equipe' | 'etats-des-lieux' | 'factures'
  | 'fiscalite' | 'fonds' | 'grand-livre' | 'honoraires' | 'impayes' | 'interventions' | 'journal' | 'locataires' | 'loyers'
  | 'mandants' | 'mandats' | 'paiements-en-ligne' | 'reversements' | 'support' | 'taches';

const filterValueSchema = z.union([z.string(), z.number(), z.boolean(), z.null(), z.array(z.union([z.string(), z.number()]))]);

export const savedViewSchema = z.object({
  id: z.string(),
  screen: z.string(),
  name: z.string(),
  filters: z.union([z.record(z.string(), filterValueSchema), z.array(z.never())]),
  is_shared: z.boolean(),
  can_edit: z.boolean(),
});

export type SavedViewFilters = Record<string, z.infer<typeof filterValueSchema>>;

export interface SavedView {
  id: string;
  name: string;
  filters: SavedViewFilters;
  isShared: boolean;
  canEdit: boolean;
}

export interface NewSavedView {
  screen: SavedViewScreen;
  name: string;
  filters: SavedViewFilters;
  isShared: boolean;
}
