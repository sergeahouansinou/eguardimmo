'use client';

import { Alert, Button, Card, Checkbox, PageHeader, SegmentedControl, Switch, TextField } from '@eguardimmo/ui';
import { useState } from 'react';
import { GenerationResults } from './GenerationResults';
import { BATCH_MAX } from './api/reportingPayloads';
import { useCreateReports, useMandants, useReportsBoard } from './hooks';
import { periodKindLabel, periodText, plural, sectionLabel } from './labels';
import { PERIOD_KINDS, SECTIONS } from './model';
import type { CreateOutcome, CreateReportsInput, MandantOption, PeriodKind, Section } from './model';
import { reportingPaths } from './paths';
import { ActionError, AgencyGate } from './parts';
import { FormSteps, STEPS } from './generate/FormSteps';
import { MandantPicker, isFull } from './generate/MandantPicker';
import type { BoardRow } from './board/schemas';
import { dashMoney } from '../finances/ownerfunds/overview/format';
import { sumMoney } from '../finances/ownerfunds/totals';
import { useAttemptKey } from '../finances/ownerfunds/attemptKey';
import { DescriptionList, ListLoading, LoadError, NoRows, noticeAfterNavigation, useGestionNavigation } from '../locataires/kit';
import { addDays, addMonths, todayIso } from '../locataires/kit/dates';

const DEFAULT_SECTIONS: readonly Section[] = ['rent', 'fees', 'payout', 'arrears', 'receipts'];

function defaultPeriod(): { start: string; end: string } {
  const monthStart = `${todayIso().slice(0, 7)}-01`;
  return { start: addMonths(monthStart, -1), end: addDays(monthStart, -1) };
}

const isKind = (value: string): value is PeriodKind => (PERIOD_KINDS as readonly string[]).includes(value);

export function GeneratePage() {
  return (
    <AgencyGate>
      <Heading />
      <GenerationForm />
    </AgencyGate>
  );
}

function Heading() {
  const { Link } = useGestionNavigation();
  return (
    <PageHeader
      Link={Link}
      breadcrumb={[{ label: 'Comptes rendus', href: reportingPaths.reports }, { label: 'Générer' }]}
      title="Générer les comptes rendus"
      subtitle="Un compte rendu de gestion par mandant, pour la période choisie. Rien n’est envoyé avant votre validation."
    />
  );
}

function GenerationForm() {
  const { search, push } = useGestionNavigation();
  const initial = defaultPeriod();
  const mandants = useMandants();
  const create = useCreateReports();
  const keyFor = useAttemptKey();
  const [kind, setKind] = useState<PeriodKind>('monthly');
  const [start, setStart] = useState(search.get('du') ?? initial.start);
  const [end, setEnd] = useState(search.get('au') ?? initial.end);
  const [chosen, setChosen] = useState<ReadonlySet<string>>(() => new Set((search.get('mandants') ?? '').split(',').filter((id) => id !== '')));
  const [sections, setSections] = useState<ReadonlySet<Section>>(new Set(DEFAULT_SECTIONS));
  const [letterhead, setLetterhead] = useState(true);
  const [reminderDetail, setReminderDetail] = useState(false);
  const [notifyMandants, setNotifyMandants] = useState(true);
  const [failure, setFailure] = useState<unknown>(null);
  const [results, setResults] = useState<CreateOutcome[] | null>(null);
  const options: MandantOption[] = mandants.data ?? [];
  const known = new Set(options.map((mandant) => mandant.partyId));
  const selectedIds = [...chosen].filter((id) => known.has(id));
  const periodReady = start !== '' && end !== '' && start <= end;
  const step = !periodReady ? 0 : selectedIds.length === 0 ? 1 : sections.size === 0 ? 2 : STEPS.length - 1;
  const blocked = selectedIds.length === 0 || sections.size === 0;
  const board = useReportsBoard(start, end, periodReady && end < addMonths(start, 12));
  const rows = new Map<string, BoardRow>((board.data?.rows ?? []).map((row) => [row.mandant.id, row]));
  const picked = selectedIds.flatMap((id) => rows.get(id) ?? []);
  const complete = board.data !== undefined && picked.length === selectedIds.length;
  const nets = picked.flatMap((row) => row.net ?? []);
  const netTotal = complete && picked.length > 0 && nets.length === picked.length ? dashMoney(sumMoney(nets)) : '—';
  const countOf = (value: (row: BoardRow) => number): string => (complete ? String(picked.reduce((total, row) => total + value(row), 0)) : '—');
  const filled = Number(periodReady) + Number(selectedIds.length > 0);

  const toggle = <T,>(current: ReadonlySet<T>, value: T, apply: (next: Set<T>) => void) => {
    const next = new Set(current);
    if (next.has(value)) next.delete(value);
    else next.add(value);
    apply(next);
  };

  const submit = async (generate: boolean) => {
    const input: CreateReportsInput = {
      kind,
      start,
      end,
      mandantIds: selectedIds,
      sections: SECTIONS.filter((section) => sections.has(section)),
      options: { letterhead, reminderDetail, receiptsAttached: false },
      generate,
      notify: notifyMandants,
    };
    setFailure(null);
    setResults(null);
    try {
      const outcomes = await create.mutateAsync({ input, key: keyFor(JSON.stringify(input)) });
      const only = outcomes.length === 1 ? outcomes[0] : undefined;
      if (only?.report && only.outcome !== 'failed') {
        noticeAfterNavigation({ title: generate ? 'Compte rendu généré' : 'Brouillon créé', description: 'Vérifiez-le puis publiez-le.' });
        push(reportingPaths.report(only.report.id));
        return;
      }
      setResults(outcomes);
    } catch (error) {
      setFailure(error);
    }
  };

  return (
    <form
      noValidate
      className="flex flex-col gap-3"
      onSubmit={(event) => {
        event.preventDefault();
      }}
    >
      <FormSteps current={step} />
      <Card id={STEPS[0].id} role="region" aria-label="Période" className="gap-3">
        <h2 className="text-block-title text-fg">Période</h2>
        <SegmentedControl
          label="Type de période"
          options={PERIOD_KINDS.map((value) => ({ value, label: periodKindLabel[value] }))}
          value={kind}
          onValueChange={(value) => { if (isKind(value)) setKind(value); }}
        />
        <div className="grid grid-cols-1 items-start gap-2 sm:grid-cols-2">
          <TextField label="Du" type="date" placeholder="AAAA-MM-JJ" required value={start} onChange={(event) => { setStart(event.target.value); }} />
          <TextField label="Au" type="date" placeholder="AAAA-MM-JJ" required value={end} onChange={(event) => { setEnd(event.target.value); }} hint="La période doit être terminée et couvrir 12 mois au plus." />
        </div>
      </Card>
      <Card id={STEPS[1].id} role="region" aria-label="Mandants" className="gap-3">
        <div className="flex flex-wrap items-center justify-between gap-2">
          <h2 className="text-block-title text-fg">Mandants</h2>
          <span className="text-caption text-fg-subtle" aria-live="polite">{`${plural(selectedIds.length, 'sélectionné', 'sélectionnés')} sur ${String(BATCH_MAX)} au plus`}</span>
        </div>
        {mandants.isError ? <LoadError title={mandants.error?.message ?? 'Les mandants n’ont pas pu être chargés'} /> : null}
        {mandants.isPending && !mandants.isError ? <ListLoading label="Chargement des mandants" /> : null}
        {mandants.data && options.length === 0 ? <NoRows>Aucun mandant : créez d’abord un mandat de gestion.</NoRows> : null}
        {options.length > 0 ? (
          <MandantPicker options={options} rows={rows} chosen={chosen} full={isFull(selectedIds.length)} onToggle={(id) => { toggle(chosen, id, setChosen); }} />
        ) : null}
        {board.isError ? <p className="text-caption text-fg-subtle">Les lots et les montants de la période sont indisponibles : la génération reste possible.</p> : null}
      </Card>
      <Card id={STEPS[2].id} role="region" aria-label="Contenu" className="gap-3">
        <h2 className="text-block-title text-fg">Contenu</h2>
        <fieldset className="grid min-w-0 grid-cols-1 gap-1.5 border-0 p-0 sm:grid-cols-2">
          <legend className="mb-1 p-0 text-caption text-fg-muted">Sections du compte rendu</legend>
          {SECTIONS.map((section) => (
            <Checkbox key={section} label={sectionLabel[section]} checked={sections.has(section)} onChange={() => { toggle(sections, section, setSections); }} />
          ))}
        </fieldset>
        <div className="flex max-w-md flex-col gap-2">
          <Switch label="Papier à en-tête" checked={letterhead} onCheckedChange={setLetterhead} />
          <Switch label="Détail des relances" checked={reminderDetail} onCheckedChange={setReminderDetail} />
        </div>
        <p className="text-caption text-fg-subtle">L’assemblage des quittances jointes n’est pas encore disponible : seule la liste des quittances est incluse.</p>
      </Card>
      <Card id={STEPS[3].id} role="region" aria-label="Diffusion" className="gap-3">
        <h2 className="text-block-title text-fg">Diffusion</h2>
        <div className="flex max-w-md flex-col gap-2">
          <Switch label="Prévenir par e-mail" checked={notifyMandants} onCheckedChange={setNotifyMandants} />
        </div>
        <p className="text-caption text-fg-subtle">Rien n’est publié à la génération : vous publiez maintenant ou planifiez la publication depuis chaque compte rendu.</p>
      </Card>
      <Card id={STEPS[4].id} role="region" aria-label="Récapitulatif" className="gap-3">
        <h2 className="text-block-title text-fg">Récapitulatif</h2>
        <DescriptionList
          termWidth="140px"
          items={[
            { term: 'Période', detail: periodReady ? periodText({ start, end }) : '—' },
            { term: 'Documents', detail: String(selectedIds.length) },
            { term: 'Lots', detail: countOf((row) => row.unit_count) },
            { term: 'Net à reverser', detail: netTotal },
            { term: 'Quittances', detail: countOf((row) => row.receipts_count) },
            { term: 'Sections', detail: String(sections.size) },
            { term: 'Prévenir par e-mail', detail: notifyMandants ? 'Oui' : 'Non' },
          ]}
        />
      </Card>
      {sections.size === 0 ? <Alert tone="warning" title="Aucune section choisie">Choisissez au moins une section du compte rendu.</Alert> : null}
      {failure === null ? null : <ActionError title="Comptes rendus non créés" error={failure} />}
      <div className="flex flex-wrap items-center justify-end gap-2">
        <span className="mr-auto text-caption text-fg-subtle">{`${String(filled)} ${filled > 1 ? 'champs obligatoires' : 'champ obligatoire'} sur 2 ${filled > 1 ? 'remplis' : 'rempli'}`}</span>
        <Button variant="ghost" onClick={() => { push(reportingPaths.reports); }}>Annuler</Button>
        <Button variant="secondary" loading={create.isPending} disabled={blocked} onClick={() => { void submit(false); }}>Enregistrer le brouillon</Button>
        <Button loading={create.isPending} disabled={blocked} onClick={() => { void submit(true); }}>
          {selectedIds.length === 0 ? 'Générer les comptes rendus' : `Générer ${plural(selectedIds.length, 'compte rendu', 'comptes rendus')}`}
        </Button>
      </div>
      {results === null ? null : <GenerationResults results={results} names={new Map(options.map((mandant) => [mandant.partyId, mandant.name]))} />}
    </form>
  );
}
