import { Suspense } from "react";
import type { ReactNode } from "react";
import { Spinner } from "@eguardimmo/ui";
import { EspacesShell } from "@/features/espaces/EspacesShell";

export default function EspacesLayout({ children }: { children: ReactNode }) {
  return (
    <Suspense
      fallback={
        <div className="flex min-h-dvh items-center justify-center">
          <Spinner size={32} label="Chargement de vos espaces" />
        </div>
      }
    >
      <EspacesShell>{children}</EspacesShell>
    </Suspense>
  );
}
