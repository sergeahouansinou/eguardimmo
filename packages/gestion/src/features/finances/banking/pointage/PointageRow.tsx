'use client';

import { Badge, Button, Checkbox, Icon, IconButton } from '@eguardimmo/ui';
import { EyeOff, FilePlus, Link2, Minus, RotateCcw, Sparkles, Undo2 } from 'lucide-react';
import { formatDateFr } from '../../../locataires/kit/dates';
import { isAcceptable } from '../LinesTable';
import type { LineAction } from '../LinesTable';
import { actionLabel, confidenceBadge, explanationText, ignoreReasonLabel, moneyText } from '../labels';
import type { BankAccount, BankLine, PairedBookLine } from '../model';

const shortDay = (iso: string): string => formatDateFr(iso).slice(0, 5);

export function PointageRow({ line, account, selected, writable, onToggle, onAction }: {
  line: BankLine;
  account: BankAccount | undefined;
  selected: boolean;
  writable: boolean;
  onToggle: (lineId: string) => void;
  onAction: (action: LineAction, line: BankLine) => void;
}) {
  const date = formatDateFr(line.bookingDate);
  const unmatched = line.state === 'unmatched';
  const settleLabel = line.direction === 'debit' ? `Créer une écriture de frais bancaires pour la ligne du ${date}` : `Créer l’écriture depuis la ligne du ${date}`;
  const books = line.bookLines ?? [];
  const connector = line.state === 'matched' ? Link2 : line.state === 'ignored' ? EyeOff : line.suggestion === null ? Minus : Sparkles;
  return (
    <li aria-label={`Ligne du ${date}, ${line.label}`} className="grid grid-cols-1 items-stretch gap-2 border-b border-line px-4 py-3 last:border-b-0 md:grid-cols-[minmax(0,1fr)_2rem_minmax(0,1fr)]">
      <div className="flex min-w-0 flex-wrap items-center gap-x-3 gap-y-1 rounded-md border border-line bg-surface px-3 py-2">
        {unmatched && writable && isAcceptable(line) ? <Checkbox label={`Choisir la ligne du ${date}`} hideLabel checked={selected} onChange={() => { onToggle(line.id); }} /> : null}
        <span className="text-caption text-fg-subtle tabular-nums">{shortDay(line.bookingDate)}</span>
        <span className="flex min-w-0 flex-1 basis-40 flex-col">
          <b className="truncate text-body font-semibold text-fg">{line.label}</b>
          <span className="truncate text-caption text-fg-subtle">
            {[account ? `Relevé ${account.bankName ?? account.label} ••${account.last4}` : null, line.counterpartyName ? `${line.counterpartyName}${line.counterpartyLast4 ? ` · ••••${line.counterpartyLast4}` : ''}` : null].filter(Boolean).join(' · ')}
          </span>
        </span>
        <span className="ml-auto text-body font-semibold text-fg tabular-nums">{moneyText(line.signedAmount, { signed: true })}</span>
        {writable ? (
          <span className="flex w-full items-center justify-end gap-1">
            {unmatched ? (
              <>
                <IconButton label={`Pointer la ligne du ${date} avec des écritures`} icon={Link2} onClick={() => { onAction('match', line); }} />
                <IconButton label={settleLabel} icon={FilePlus} onClick={() => { onAction('settle', line); }} />
                <IconButton label={`Ignorer la ligne du ${date}`} icon={EyeOff} onClick={() => { onAction('ignore', line); }} />
              </>
            ) : null}
            {line.state === 'matched' && line.matchId !== null ? <IconButton label={`Défaire le pointage de la ligne du ${date}`} icon={Undo2} variant="danger" onClick={() => { onAction('undo', line); }} /> : null}
            {line.state === 'ignored' ? <IconButton label={`Restaurer la ligne du ${date}`} icon={RotateCcw} onClick={() => { onAction('restore', line); }} /> : null}
          </span>
        ) : null}
      </div>
      <span aria-hidden="true" className="hidden items-center justify-center text-fg-subtle md:flex">
        <Icon icon={connector} />
      </span>
      <div className="flex min-w-0 flex-wrap items-center justify-between gap-2 rounded-md border border-line bg-page px-3 py-2">
        <Counterpart line={line} books={books} />
        {writable && unmatched && isAcceptable(line) ? (
          <Button size="sm" aria-label={`Valider la proposition pour la ligne du ${date}`} onClick={() => { onAction('accept', line); }}>
            Valider
          </Button>
        ) : null}
        {writable && unmatched && line.suggestion === null && line.direction === 'debit' ? (
          <Button variant="secondary" size="sm" aria-label={`Créer les frais bancaires de la ligne du ${date}`} onClick={() => { onAction('settle', line); }}>
            Créer
          </Button>
        ) : null}
      </div>
    </li>
  );
}

function Entries({ books }: { books: readonly PairedBookLine[] }) {
  return books.map((book) => (
    <span key={book.lineId} className="flex min-w-0 flex-col">
      <b className="truncate text-body font-semibold text-fg">{book.entryLabel ?? 'Écriture sans libellé'}</b>
      <span className="truncate text-caption text-fg-subtle">{[book.entryReference, formatDateFr(book.entryDate), moneyText(book.amount)].filter(Boolean).join(' · ')}</span>
    </span>
  ));
}

function Counterpart({ line, books }: { line: BankLine; books: readonly PairedBookLine[] }) {
  if (line.state === 'ignored') return <span className="text-body text-fg-muted">{line.ignoreReason ? ignoreReasonLabel[line.ignoreReason] : 'Ignorée'}</span>;
  if (line.state === 'matched') {
    return (
      <span className="flex min-w-0 flex-col gap-1">
        <Entries books={books} />
        <Badge tone="success">Pointée</Badge>
      </span>
    );
  }
  if (line.suggestion === null) {
    return (
      <span className="flex min-w-0 flex-col">
        <b className="text-body font-semibold text-fg">Aucune écriture</b>
        <span className="text-caption text-fg-subtle">{line.direction === 'debit' ? 'Créer une écriture de frais bancaires' : 'Aucune proposition'}</span>
      </span>
    );
  }
  const badge = confidenceBadge[line.suggestion.confidence];
  return (
    <span className="flex min-w-0 flex-col gap-1">
      <Entries books={books} />
      <span className="flex flex-wrap items-center gap-1">
        <Badge tone={badge.tone}>{badge.label}</Badge>
        <span className="text-body text-fg">{actionLabel[line.suggestion.action]}</span>
      </span>
      <span className="text-caption text-fg-subtle">{explanationText(line.suggestion.codes)}</span>
    </span>
  );
}
