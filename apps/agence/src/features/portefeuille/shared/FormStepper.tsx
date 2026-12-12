"use client";

import { Icon, cx } from "@eguardimmo/ui";
import { Check } from "lucide-react";
import type { ReactNode } from "react";

export interface FormStep {
  id: string;
  label: string;
  done?: boolean;
}

export const stepAnchorId = (id: string): string => `etape-${id}`;

export function FormStepper({ steps }: { steps: readonly FormStep[] }) {
  return (
    <nav aria-label="Aller à une section du formulaire" className="flex min-w-0 flex-wrap items-center gap-x-2 gap-y-1">
      <span className="text-caption text-fg-subtle">Aller à</span>
      <ol className="flex min-w-0 flex-wrap gap-1">
        {steps.map((step, position) => (
          <li key={step.id} className="min-w-0">
            <button
              type="button"
              onClick={() => { document.getElementById(stepAnchorId(step.id))?.scrollIntoView({ block: "start" }); }}
              className="inline-flex h-7 max-w-full cursor-pointer items-center gap-1.5 rounded-full border border-line bg-surface px-2 text-caption font-medium text-fg-muted hover:bg-muted focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus"
            >
              <span
                aria-hidden="true"
                className={cx(
                  "flex size-4 shrink-0 items-center justify-center rounded-full text-[10px] leading-none font-semibold",
                  step.done === true ? "bg-success text-success-fg" : "bg-muted text-fg-muted",
                )}
              >
                {step.done === true ? <Icon icon={Check} size={14} className="size-3" /> : position + 1}
              </span>
              <span className="truncate">{step.label}</span>
              {step.done === true ? <span className="sr-only">, renseignée</span> : null}
            </button>
          </li>
        ))}
      </ol>
    </nav>
  );
}

export function StepAnchor({ id, children }: { id: string; children: ReactNode }) {
  return (
    <div id={stepAnchorId(id)} className="scroll-mt-20">
      {children}
    </div>
  );
}
