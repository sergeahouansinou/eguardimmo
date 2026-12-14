'use client';

import { useProfessionalCard } from './hooks';

const date = new Intl.DateTimeFormat('fr-FR', { day: '2-digit', month: '2-digit', year: 'numeric', timeZone: 'UTC' });

export function ProfessionalCardExpiry() {
  const query = useProfessionalCard();
  const card = query.data;
  let value = 'Chargement…';
  if (query.isError) value = 'Non vérifiable pour le moment';
  else if (card === null) value = 'Aucune carte enregistrée dans Conformité';
  else if (card !== undefined) value = card.expiresOn === null ? 'Sans échéance' : date.format(new Date(card.expiresOn));
  return (
    <dl className="flex min-w-0 flex-col gap-0.5 border-t border-line pt-3">
      <dt className="text-caption text-fg-subtle">Valable jusqu’au</dt>
      <dd className="text-body font-medium text-fg">{value}</dd>
      <dd className="text-caption text-fg-subtle">Se gère dans Conformité.</dd>
    </dl>
  );
}
