'use client';

import { Icon } from '@eguardimmo/ui';
import { Check } from 'lucide-react';

export const STEPS = [
  { id: 'etape-periode', label: 'Période' },
  { id: 'etape-mandants', label: 'Mandants' },
  { id: 'etape-contenu', label: 'Contenu' },
  { id: 'etape-diffusion', label: 'Diffusion' },
  { id: 'etape-recapitulatif', label: 'Récapitulatif' },
] as const;

export function FormSteps({ current }: { current: number }) {
  return (
    <nav aria-label="Sections du formulaire" className="flex flex-wrap items-center gap-x-3 gap-y-1 text-caption">
      <span className="text-fg-subtle">Aller à</span>
      <ol aria-label="Étapes de la génération" className="flex flex-wrap items-center gap-x-3 gap-y-1">
        {STEPS.map((step, index) => (
          <li key={step.id} aria-current={index === current ? 'step' : undefined}>
            <a href={`#${step.id}`} className="inline-flex min-h-6 items-center gap-1.5 text-action-on-subtle underline-offset-2 hover:underline">
              {index < current ? (
                <Icon icon={Check} size={14} />
              ) : (
                <span aria-hidden="true" className="inline-flex size-[18px] items-center justify-center rounded-full bg-muted font-semibold text-fg-muted">{index + 1}</span>
              )}
              <span className={index === current ? 'font-semibold' : undefined}>{step.label}</span>
            </a>
          </li>
        ))}
      </ol>
    </nav>
  );
}
