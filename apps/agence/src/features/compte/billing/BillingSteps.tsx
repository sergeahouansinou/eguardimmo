import { cx } from "@eguardimmo/ui";

const STEPS = ["Formule", "Paiement"] as const;

export function BillingSteps({ current }: { current: 1 | 2 }) {
  return (
    <ol aria-label="Étapes du changement de formule" className="flex items-center gap-2 text-caption">
      {STEPS.map((label, index) => {
        const number = index + 1;
        const active = number === current;
        return (
          <li key={label} aria-current={active ? "step" : undefined} className="flex items-center gap-2">
            <span className={cx("inline-flex size-5 items-center justify-center rounded-full", active ? "bg-action text-on-action" : "bg-muted text-fg-subtle")}>{number}</span>
            <span className={active ? "text-fg" : "text-fg-subtle"}>{label}</span>
            {number < STEPS.length ? <span aria-hidden="true" className="h-px w-6 bg-line" /> : null}
          </li>
        );
      })}
    </ol>
  );
}
