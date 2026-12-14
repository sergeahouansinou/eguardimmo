import { plural } from "@/features/portefeuille/labels";
import type { ReactNode } from "react";

export interface FactBarProps {
  filled: number;
  total: number;
  status?: ReactNode;
  children: ReactNode;
}

export function FactBar({ filled, total, status, children }: FactBarProps) {
  return (
    <div className="sticky bottom-0 z-10 flex flex-wrap items-center gap-3 rounded-lg border border-line bg-surface px-4 py-3 shadow-sm">
      <p aria-live="polite" className="flex flex-wrap items-center gap-2 text-body text-fg-muted">
        <span aria-hidden="true" className="inline-flex h-1.5 w-28 overflow-hidden rounded-full bg-muted">
          <span className="h-full bg-action" style={{ width: `${String(total === 0 ? 0 : Math.round((filled * 100) / total))}%` }} />
        </span>
        {`${plural(filled, "champ obligatoire", "champs obligatoires")} sur ${String(total)} ${filled > 1 ? "remplis" : "rempli"}`}
      </p>
      {status ? <p className="text-body text-fg-muted">{status}</p> : null}
      <div className="flex w-full flex-wrap items-center justify-end gap-2 sm:ml-auto sm:w-auto">{children}</div>
    </div>
  );
}
