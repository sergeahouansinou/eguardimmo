"use client";

import { AgencyPortfolioProvider, BiensRoot as GestionBiensRoot } from "@eguardimmo/gestion/biens";
import type { BiensEnvironment } from "@eguardimmo/gestion/biens";
import { StaffWriteButton } from "@eguardimmo/messagerie";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useMemo } from "react";
import type { ReactNode } from "react";
import { dataSource } from "@/lib/env";

function GestionBiens({ children }: { children: ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const environment = useMemo<BiensEnvironment>(
    () => ({
      Link,
      pathname,
      push: (href: string) => { router.push(href); },
      mandat: {
        writeToTenant: (target) => (
          <StaffWriteButton
            {...(target.label ? { label: target.label, variant: "secondary" } : {})}
            target={{
              kind: "tenant",
              partyId: target.partyId,
              partyName: target.partyName,
              links: target.leases,
              ...(target.defaultLeaseId ? { defaultLinkId: target.defaultLeaseId } : {}),
            }}
          />
        ),
      },
    }),
    [pathname, router],
  );
  return (
    <GestionBiensRoot mode="api" environment={environment}>
      <AgencyPortfolioProvider>{children}</AgencyPortfolioProvider>
    </GestionBiensRoot>
  );
}

export function BiensRoot({ children }: { children: ReactNode }) {
  if (dataSource !== "api") return children;
  return <GestionBiens>{children}</GestionBiens>;
}
