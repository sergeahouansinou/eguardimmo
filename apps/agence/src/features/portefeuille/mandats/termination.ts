import { TERMINATION_REASONS } from "../forms";
import type { TerminationFormValues } from "../forms";

export const TERMINATION_TODO = [
  "Solder les comptes et verser le reversement final",
  "Remettre au mandant les dépôts de garantie",
  "Informer les locataires par courrier",
  "Transférer les dossiers à un nouveau gestionnaire",
];

export const terminationReasonLabel = (reason: TerminationFormValues["reason"]): string => TERMINATION_REASONS.find((item) => item.value === reason)?.label ?? reason;
