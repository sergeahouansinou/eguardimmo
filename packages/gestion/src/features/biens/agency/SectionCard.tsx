'use client';

import { Card, CardTitle } from '@eguardimmo/ui';
import { useId } from 'react';
import type { ReactNode } from 'react';

export function SectionCard({ title, action, children }: { title: string; action?: ReactNode; children: ReactNode }) {
  const id = useId();
  return (
    <Card role="region" aria-labelledby={id} className="min-w-0 gap-2">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <CardTitle as="h2" id={id}>
          {title}
        </CardTitle>
        {action}
      </div>
      {children}
    </Card>
  );
}
