"use client";

import { Button } from "@eguardimmo/ui";
import { useState } from "react";
import { AuthCard, AuthHeading } from "@/components/AuthCard";
import { CodeInput } from "@/components/CodeInput";
import { DemoNotice } from "@/components/DemoNotice";
import { FormAlert } from "@/components/FormAlert";
import { AltLine, TextLink } from "@/components/TextLink";
import { useRequestEmailCode, useVerifyEmailCode } from "@/features/auth/queries";
import { totpCodeSchema } from "@/features/auth/schemas";
import type { useReturnContext } from "@/features/auth/useReturnContext";
import { formatDuration } from "@/lib/format";
import { ROUTES } from "@/lib/routes";
import { useCountdown } from "@/lib/useCountdown";
import { ChallengeAlerts, useChallengeState } from "./challenge";

type SendFailure = { kind: "limit"; seconds: number } | { kind: "expired" } | { kind: "technical" } | null;
type ReturnContext = ReturnType<typeof useReturnContext>;

export function useEmailCode(onSent: () => void) {
  const request = useRequestEmailCode();
  const [sent, setSent] = useState(false);
  const [resendSeconds, setResendSeconds] = useState(0);
  const [failure, setFailure] = useState<SendFailure>(null);
  const resendRemaining = useCountdown(resendSeconds);

  const send = async () => {
    setFailure(null);
    setResendSeconds(0);
    try {
      const result = await request.mutateAsync();
      if (result.status === "sent") {
        setSent(true);
        setResendSeconds(result.resendAfterSeconds);
        onSent();
      } else if (result.status === "locked") setFailure({ kind: "limit", seconds: result.retryAfterSeconds });
      else setFailure({ kind: "expired" });
    } catch {
      setFailure({ kind: "technical" });
    }
  };

  return { sent, send, sending: request.isPending, resendRemaining, failure, clearFailure: () => { setFailure(null); } };
}

export function EmailSendAlerts({ context, failure }: { context: ReturnContext; failure: SendFailure }) {
  if (failure?.kind === "limit") {
    return (
      <FormAlert tone="warning" title="Trop de codes demandés." focusOnMount>
        Vous pourrez en demander un autre dans {formatDuration(failure.seconds)}.
      </FormAlert>
    );
  }
  if (failure?.kind === "expired") {
    return (
      <FormAlert tone="warning" title="Votre vérification a expiré." focusOnMount>
        Reprenez la connexion depuis le début. <TextLink href={context.to(ROUTES.connexion)}>Retour à la connexion</TextLink>
      </FormAlert>
    );
  }
  if (failure?.kind === "technical") {
    return (
      <FormAlert tone="danger" title="Envoi impossible pour le moment." focusOnMount>
        Une erreur est survenue. Réessayez dans un instant.
      </FormAlert>
    );
  }
  return null;
}

export function EmailCodeStep({
  context,
  email,
  onBack,
}: {
  context: ReturnContext;
  email: ReturnType<typeof useEmailCode>;
  onBack: () => void;
}) {
  const verify = useVerifyEmailCode();
  const state = useChallengeState();
  const [code, setCode] = useState("");
  const [focusSignal, setFocusSignal] = useState(0);

  const submit = async () => {
    const parsed = totpCodeSchema.safeParse(code);
    if (!parsed.success) {
      state.setProblem("format");
      return;
    }
    state.clear();
    email.clearFailure();
    try {
      const result = await verify.mutateAsync(parsed.data);
      if (result.status === "authenticated") {
        context.afterAuthentication();
        return;
      }
      state.apply(result);
      setCode("");
      setFocusSignal((value) => value + 1);
    } catch {
      state.setProblem("technical");
    }
  };

  return (
    <AuthCard label="Code reçu par e-mail">
      <AuthHeading
        title="Code reçu par e-mail"
        description="Saisissez le code à 6 chiffres envoyé à l’adresse e-mail de votre compte. Il est valable 10 minutes."
      />
      {state.problem === "invalid" ? (
        <FormAlert tone="danger" title="Code incorrect." focusOnMount>
          Vérifiez le dernier e-mail reçu ou demandez un nouveau code.
        </FormAlert>
      ) : null}
      {state.problem === "format" ? (
        <FormAlert tone="danger" title="Le code comporte 6 chiffres." focusOnMount>
          Saisissez les 6 chiffres reçus par e-mail.
        </FormAlert>
      ) : null}
      <ChallengeAlerts problem={state.problem} locked={state.locked} remaining={state.remaining} context={context} />
      <EmailSendAlerts context={context} failure={email.failure} />
      <form
        noValidate
        onSubmit={(event) => {
          event.preventDefault();
          void submit();
        }}
        className="flex flex-col gap-4"
      >
        <CodeInput
          label="Code reçu par e-mail"
          value={code}
          onChange={setCode}
          invalid={state.problem === "invalid" || state.problem === "format"}
          disabled={state.locked}
          focusOnMount
          focusSignal={focusSignal}
        />
        <Button type="submit" loading={verify.isPending} disabled={state.locked} className="w-full">
          Valider le code
        </Button>
      </form>
      <AltLine>
        <Button
          variant="link"
          size="sm"
          loading={email.sending}
          disabled={email.resendRemaining > 0}
          onClick={() => void email.send()}
        >
          {email.resendRemaining > 0 ? `Renvoyer le code dans ${formatDuration(email.resendRemaining)}` : "Renvoyer le code"}
        </Button>
      </AltLine>
      <AltLine>
        <Button variant="link" size="sm" onClick={onBack}>
          Revenir au code de l’application
        </Button>
      </AltLine>
      <DemoNotice>Code e-mail de démonstration : 730164.</DemoNotice>
    </AuthCard>
  );
}
