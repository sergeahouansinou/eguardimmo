"use client";

import { Alert, Button } from "@eguardimmo/ui";
import type { ReactNode } from "react";
import { useState } from "react";
import { billingErrorMessage } from "./errors";
import type { useOpenPortal } from "./queries";

export interface PortalAccess {
  portal: ReturnType<typeof useOpenPortal>;
  guard: (error: unknown, replay: () => void) => boolean;
  navigate: (url: string) => void;
}

export function PortalButton({ portal, guard, navigate, children }: PortalAccess & { children: ReactNode }) {
  const [error, setError] = useState<string | null>(null);
  const open = () => {
    setError(null);
    portal.mutate(undefined, {
      onSuccess: (url) => {
        navigate(url);
      },
      onError: (failure) => {
        if (guard(failure, open)) return;
        setError(billingErrorMessage(failure));
      },
    });
  };

  return (
    <>
      {error ? <Alert tone="danger">{error}</Alert> : null}
      <div>
        <Button variant="secondary" loading={portal.isPending} onClick={open}>
          {children}
        </Button>
      </div>
    </>
  );
}
