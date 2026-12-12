import { downloadCsv, toCsv } from "@/lib/csv";
import { matchesQuery } from "@/lib/text";
import { CATEGORY_LABELS, KIND_LABELS, PRICE_UNIT_LABELS, STATUS_LABELS, missingLabels } from "./labels";
import { KINDS } from "./schemas";
import type { Kind, Listing, Status } from "./schemas";
import type { Money } from "@/features/org/schemas";

export type RentBand = "all" | "low" | "mid" | "high";

export interface ListingFilters {
  search: string;
  place: string;
  kind: Kind | "all";
  rent: RentBand;
}

export const NO_LISTING_FILTERS: ListingFilters = { search: "", place: "all", kind: "all", rent: "all" };

export const RENT_BANDS: readonly { value: RentBand; label: string }[] = [
  { value: "all", label: "Tous" },
  { value: "low", label: "Moins de 500" },
  { value: "mid", label: "De 500 à 1 000" },
  { value: "high", label: "Plus de 1 000" },
];

const LOW_LIMIT = 500;
const HIGH_LIMIT = 1000;

export const toKind = (value: string): Kind | "all" => KINDS.find((kind) => kind === value) ?? "all";

export const toRentBand = (value: string): RentBand => RENT_BANDS.find((band) => band.value === value)?.value ?? "all";

function fractionDigits(currency: string): number {
  return new Intl.NumberFormat("fr-FR", { style: "currency", currency }).resolvedOptions().maximumFractionDigits ?? 2;
}

export const majorAmount = (money: Money): number => money.amount / 10 ** fractionDigits(money.currency);

function bandOf(listing: Listing): RentBand | null {
  if (listing.price === null) return null;
  const major = majorAmount(listing.price);
  if (major < LOW_LIMIT) return "low";
  return major <= HIGH_LIMIT ? "mid" : "high";
}

export function filterListings(listings: readonly Listing[], filters: ListingFilters): Listing[] {
  return listings.filter(
    (listing) =>
      matchesQuery(filters.search, listing.title ?? "", listing.city?.name ?? "", listing.neighbourhood ?? "", listing.publicRef) &&
      (filters.place === "all" || listing.city?.name === filters.place || listing.neighbourhood === filters.place) &&
      (filters.kind === "all" || listing.kind === filters.kind) &&
      (filters.rent === "all" || bandOf(listing) === filters.rent),
  );
}

export function placeOptions(listings: readonly Listing[]): string[] {
  const places = listings.flatMap((listing) => [listing.city?.name, listing.neighbourhood]).filter((place): place is string => place !== null && place !== undefined && place !== "");
  return [...new Set(places)].sort((a, b) => a.localeCompare(b, "fr"));
}

export function statusCounts(listings: readonly Listing[]): Record<Status | "all", number> {
  const count = (status: Status) => listings.filter((listing) => listing.status === status).length;
  return { all: listings.length, draft: count("draft"), published: count("published"), archived: count("archived") };
}

export interface DraftsToComplete {
  count: number;
  missing: string;
}

export function draftsToComplete(listings: readonly Listing[]): DraftsToComplete {
  const drafts = listings.filter((listing) => listing.status === "draft" && listing.missing.length > 0);
  return { count: drafts.length, missing: missingLabels([...new Set(drafts.flatMap((listing) => listing.missing))]) };
}

const EXPORT_HEADER = ["Référence", "Titre", "Statut", "Type de location", "Type de bien", "Ville", "Quartier", "Prix", "Devise", "Unité du prix", "Publiée le"] as const;

function priceCell(money: Money | null): string {
  if (money === null) return "";
  const digits = fractionDigits(money.currency);
  return (money.amount / 10 ** digits).toFixed(digits);
}

export function listingsCsv(listings: readonly Listing[]): string {
  return toCsv(
    EXPORT_HEADER,
    listings.map((listing) => [
      listing.publicRef,
      listing.title ?? "",
      STATUS_LABELS[listing.status],
      KIND_LABELS[listing.kind],
      CATEGORY_LABELS[listing.category],
      listing.city?.name ?? "",
      listing.neighbourhood ?? "",
      priceCell(listing.price),
      listing.price?.currency ?? "",
      PRICE_UNIT_LABELS[listing.priceUnit],
      listing.publishedAt?.slice(0, 10) ?? "",
    ]),
  );
}

export function exportListings(listings: readonly Listing[]): void {
  downloadCsv("annonces.csv", listingsCsv(listings));
}
