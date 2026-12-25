"use client";

import { useState } from "react";
import { FormAlert } from "@/components/FormAlert";
import { TextLink } from "@/components/TextLink";
import type { TwoFactorResult } from "@/features/auth/source";
import type { useReturnContext } from "@/features/auth/useReturnContext";
import { formatDuration } from "@/lib/format";
import { ROUTES } from "@/lib/routes";
import { useCountdown } from "@/lib/useCountdown";

export type Problem = "invalid" | "locked" | "expired" | "technical" | "format" | null;

export function useChallengeState() {
  const [problem, setProblem] = useState<Problem>(null);
  const [lockSeconds, setLockSeconds] = useState(0);
  const remaining = useCountdown(lockSeconds);
  const clear = () => {
    setProblem(null);
    setLockSeconds(0);
  };
  const apply = (result: TwoFactorResult) => {
    if (result.status === "invalid_code") setProblem("invalid");
    else if (result.status === "challenge_expired") setProblem("expired");
    else if (result.status === "locked") {
      setLockSeconds(result.retryAfterSeconds);
      setProblem("locked");
    }
  };
  return { problem, setProblem, clear, remaining, locked: problem === "locked" && remaining > 0, apply };
}

export function ChallengeAlerts({
  problem,
  locked,
  remaining,
  context,
}: {
  problem: Problem;
  locked: boolean;
  remaining: number;
  context: ReturnType<typeof useReturnContext>;
}) {
  return (
    <>
      {problem === "locked" && locked ? (
        <FormAlert tone="warning" title="Trop de tentatives.">
          Réessayez dans {formatDuration(remaining)}.
        </FormAlert>
      ) : null}
      {problem === "expired" ? (
        <FormAlert tone="warning" title="Votre vérification a expiré." focusOnMount>
          Reprenez la connexion depuis le début. <TextLink href={context.to(ROUTES.connexion)}>Retour à la connexion</TextLink>
        </FormAlert>
      ) : null}
      {problem === "technical" ? (
        <FormAlert tone="danger" title="Vérification impossible pour le moment." focusOnMount>
          Une erreur est survenue. Réessayez dans un instant.
        </FormAlert>
      ) : null}
    </>
  );
}
