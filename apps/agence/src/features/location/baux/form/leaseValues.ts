import { euroInput } from "@eguardimmo/gestion";
import type { Lease, LeaseInput } from "@eguardimmo/gestion";

export const DURATIONS = [
  { value: "12", label: "12 mois" },
  { value: "24", label: "24 mois" },
  { value: "36", label: "36 mois, 3 ans" },
  { value: "72", label: "72 mois, 6 ans" },
];

export const LEASE_TYPES = [
  { value: "vide", label: "Location vide, 3 ans" },
  { value: "meuble", label: "Location meublée, 1 an" },
];

export const DUE_DAYS = Array.from({ length: 28 }, (_, index) => ({ value: String(index + 1), label: index === 0 ? "Le 1er du mois" : `Le ${String(index + 1)} du mois` }));

export const emptyValues = (unitId: string, tenantId: string, start: string): LeaseInput => ({
  unitId,
  furnished: false,
  start,
  durationMonths: "36",
  tenantIds: tenantId === "" ? [] : [tenantId],
  paymentMethod: "virement",
  note: "",
  rent: "",
  charges: "",
  deposit: "",
  dueDay: "1",
  asDraft: false,
});

export const conditionsOf = (lease: Lease) => ({
  furnished: lease.furnished,
  durationMonths: String(lease.durationMonths),
  paymentMethod: lease.paymentMethod,
  note: lease.note,
  rent: lease.rent === 0 ? "" : euroInput(lease.rent),
  charges: euroInput(lease.charges),
  deposit: euroInput(lease.deposit),
  dueDay: String(lease.dueDay),
});

export const valuesOf = (lease: Lease): LeaseInput => ({ unitId: lease.unitId, start: lease.start, tenantIds: lease.tenantIds, asDraft: false, ...conditionsOf(lease) });
