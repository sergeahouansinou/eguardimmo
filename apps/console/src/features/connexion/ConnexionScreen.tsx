'use client';

import { Alert, Button, TextField, useCountdown } from '@eguardimmo/ui';
import Image from 'next/image';
import { useRouter } from 'next/navigation';
import { useEffect, useState } from 'react';
import { loginInputSchema, LOGIN_FAILURE_MESSAGE } from '@/console/schemas';
import { useConsoleSource } from '@/console/source';
import { useZodForm } from '@/lib/useZodForm';

type Failure = { kind: 'invalid' } | { kind: 'locked'; seconds: number } | { kind: 'send-limit'; seconds: number } | { kind: 'technical' } | null;

function delayLabel(seconds: number): string {
  const minutes = Math.max(1, Math.ceil(seconds / 60));
  return `${String(minutes)} ${minutes > 1 ? 'minutes' : 'minute'}`;
}

export function ConnexionScreen() {
  const router = useRouter();
  const source = useConsoleSource();
  const [failure, setFailure] = useState<Failure>(null);
  const [byEmail, setByEmail] = useState(false);
  const [sending, setSending] = useState(false);
  const [resendSeconds, setResendSeconds] = useState(0);
  const resendRemaining = useCountdown(resendSeconds);
  const form = useZodForm(loginInputSchema, { email: '', password: '', code: '' });
  const { register, handleSubmit, setFocus, resetField, trigger, getValues, formState } = form;

  useEffect(() => {
    setFocus('email');
  }, [setFocus]);

  const submit = handleSubmit(async (values) => {
    setFailure(null);
    try {
      const result = byEmail ? await source.auth.loginWithEmailCode(values) : await source.auth.login(values);
      if (result.status === 'ok') {
        router.replace('/');
        return;
      }
      resetField('password');
      resetField('code');
      setFailure(result.status === 'locked' ? { kind: 'locked', seconds: result.retryAfterSeconds } : { kind: 'invalid' });
    } catch {
      setFailure({ kind: 'technical' });
    }
  });

  const requestCode = async () => {
    setFailure(null);
    if (!(await trigger(['email', 'password'], { shouldFocus: true }))) return;
    setSending(true);
    setResendSeconds(0);
    try {
      const result = await source.auth.requestEmailCode({ email: getValues('email'), password: getValues('password') });
      if (result.status === 'sent') {
        setByEmail(true);
        setResendSeconds(result.resendAfterSeconds);
        resetField('code');
        setFocus('code');
      } else if (result.status === 'locked') {
        setFailure({ kind: 'send-limit', seconds: result.retryAfterSeconds });
      } else {
        resetField('password');
        setFailure({ kind: 'invalid' });
      }
    } catch {
      setFailure({ kind: 'technical' });
    } finally {
      setSending(false);
    }
  };

  const backToApplicationCode = () => {
    setByEmail(false);
    setFailure(null);
    resetField('code');
  };

  return (
    <div className="flex min-h-dvh flex-col items-center bg-page px-4 py-10 sm:pt-16">
      <main id="contenu" className="flex w-full max-w-[420px] flex-col gap-4">
        <div className="flex items-center gap-2.5">
          <Image src="/logo.png" alt="" width={28} height={28} className="size-7 rounded-full" priority />
          <span className="inline-flex h-7 items-center rounded-sm bg-action-subtle px-2.5 text-caption font-semibold text-action-on-subtle">
            Console opérateur
          </span>
        </div>
        <section className="flex flex-col gap-4 rounded-lg border border-line bg-surface p-5 sm:p-6" aria-labelledby="connexion-titre">
          <header className="flex flex-col gap-1">
            <h1 id="connexion-titre" className="text-page-title">
              Connexion opérateur
            </h1>
            <p className="text-body text-fg-muted">
              Accès réservé à l’équipe opérateur. Le code de double authentification est demandé à chaque connexion.
            </p>
          </header>
          {failure?.kind === 'invalid' ? <Alert tone="danger">{LOGIN_FAILURE_MESSAGE}</Alert> : null}
          {failure?.kind === 'locked' ? (
            <Alert tone="warning" title="Connexion temporairement bloquée">
              {`Trop de tentatives. Réessayez dans ${delayLabel(failure.seconds)}.`}
            </Alert>
          ) : null}
          {failure?.kind === 'send-limit' ? (
            <Alert tone="warning" title="Trop de codes demandés">
              {`Vous pourrez en demander un autre dans ${delayLabel(failure.seconds)}.`}
            </Alert>
          ) : null}
          {byEmail && failure === null ? (
            <Alert tone="info">
              Un code à 6 chiffres a été envoyé à l’adresse e-mail du compte, valable 10 minutes. Saisissez-le avec votre mot de passe.
            </Alert>
          ) : null}
          {failure?.kind === 'technical' ? (
            <Alert tone="danger">La connexion a échoué. Réessayez dans un instant.</Alert>
          ) : null}
          <form noValidate onSubmit={(event) => void submit(event)} className="flex flex-col gap-3">
            <TextField
              label="E-mail"
              type="email"
              autoComplete="username"
              placeholder="prenom.nom@eguardimmo.fr"
              error={formState.errors.email?.message}
              {...register('email')}
            />
            <TextField
              label="Mot de passe"
              type="password"
              autoComplete="current-password"
              placeholder="Votre mot de passe"
              error={formState.errors.password?.message}
              {...register('password')}
            />
            <TextField
              label={byEmail ? 'Code reçu par e-mail' : 'Code à 6 chiffres'}
              inputMode="numeric"
              autoComplete="one-time-code"
              placeholder="123 456"
              error={formState.errors.code?.message}
              {...register('code')}
            />
            <Button type="submit" loading={formState.isSubmitting}>
              Se connecter
            </Button>
          </form>
          <div className="flex flex-col items-center gap-2">
            <Button
              variant="link"
              size="sm"
              loading={sending}
              disabled={byEmail && resendRemaining > 0}
              onClick={() => void requestCode()}
            >
              {!byEmail
                ? 'Recevoir un code par e-mail'
                : resendRemaining > 0
                  ? `Renvoyer le code dans ${String(resendRemaining)} s`
                  : 'Renvoyer le code'}
            </Button>
            {byEmail ? (
              <Button variant="link" size="sm" onClick={backToApplicationCode}>
                Revenir au code de l’application
              </Button>
            ) : null}
          </div>
          <p className="text-caption text-fg-subtle">
            Code de secours ou mot de passe oublié : passez par l’administrateur de la console, qui réinitialise votre accès.
          </p>
        </section>
      </main>
    </div>
  );
}
