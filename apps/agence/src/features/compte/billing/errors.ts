import { ApiError, ApiUnreachableError } from "@eguardimmo/api";

export class UnexpectedBillingResponseError extends Error {
  constructor() {
    super("Le serveur a répondu de façon inattendue. Réessayez dans un instant.");
    this.name = "UnexpectedBillingResponseError";
  }
}

const BY_CODE: Readonly<Record<string, string>> = {
  two_factor_required: "Activez la double authentification sur votre compte pour gérer l’abonnement.",
  reauthentication_required: "Confirmez votre identité avec un code de double authentification avant de continuer.",
  role_forbidden: "Seuls le titulaire et les administrateurs de l’agence gèrent l’abonnement.",
};

export function billingErrorMessage(error: unknown): string {
  if (error instanceof ApiUnreachableError) return "Le serveur est injoignable. Vérifiez votre connexion puis réessayez.";
  if (error instanceof UnexpectedBillingResponseError) return error.message;
  if (error instanceof ApiError) {
    const known = BY_CODE[error.code];
    if (known) return known;
    if (error.status === 429) return "Trop de tentatives. Patientez une minute avant de réessayer.";
    if (error.status === 403) return "Seuls le titulaire et les administrateurs de l’agence gèrent l’abonnement.";
    return error.message;
  }
  return "Une erreur est survenue. Réessayez dans un instant.";
}
