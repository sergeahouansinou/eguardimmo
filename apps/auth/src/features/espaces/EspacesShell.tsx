"use client";

import Image from "next/image";
import Link from "next/link";
import type { ReactNode } from "react";
import { useSession } from "@/features/auth/queries";
import { AccountMenu } from "@/features/compte/AccountMenu";
import { ROUTES } from "@/lib/routes";

export function EspacesShell({ children }: { children: ReactNode }) {
  const session = useSession();

  return (
    <div className="flex min-h-dvh flex-col">
      <header className="sticky top-0 z-40 flex h-14 shrink-0 items-center gap-3 border-b border-line bg-surface px-3 md:px-4">
        <Link
          href={ROUTES.profils}
          aria-label="eGuardImmo, mes espaces"
          className="shrink-0 rounded-full focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus"
        >
          <Image src="/logo.png" alt="" width={24} height={24} className="size-6 rounded-full" priority />
        </Link>
        <span className="inline-flex h-7 items-center rounded-sm bg-action-subtle px-2.5 text-caption font-semibold text-action-on-subtle md:text-[13px]">
          Mes espaces
        </span>
        {session.data ? (
          <div className="ml-auto">
            <AccountMenu session={session.data} />
          </div>
        ) : null}
      </header>
      <main id="contenu" className="mx-auto flex w-full max-w-[1280px] flex-1 flex-col gap-4 px-4 py-8 md:px-6 md:pt-10">
        {children}
      </main>
    </div>
  );
}
