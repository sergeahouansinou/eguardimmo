import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { useEffect } from 'react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { useCertificates } from '../../conformite/hooks';
import { useInterventions } from '../../maintenance/hooks';
import { orgInfoStub } from '../../orgapi/testing';
import { interventionFixture, occurrence, planningStub, planningTask, renderAgenda } from '../agenda/testing';
import { AgencyAgendaPage } from './AgencyAgendaPage';
import type { AgendaExtraFlowProps } from './AgencyAgendaPage';

vi.mock('../../maintenance/hooks', () => ({ MAINTENANCE_ROOT: ['gestion', 'maintenance'], useInterventions: vi.fn() }));
vi.mock('../../conformite/hooks', () => ({ CONFORMITE_ROOT: ['gestion', 'conformite'], useCertificates: vi.fn() }));

const page = <T,>(items: T[]) => ({ data: { items, nextCursor: null }, isError: false, isPending: false, error: null });

beforeEach(() => {
  vi.useFakeTimers({ toFake: ['Date'] });
  vi.setSystemTime(new Date('2026-11-18T10:00:00Z'));
  vi.mocked(useInterventions).mockReturnValue(page([]));
  vi.mocked(useCertificates).mockReturnValue(page([]));
});

afterEach(() => {
  vi.useRealTimers();
  vi.resetAllMocks();
});

const visit = occurrence({
  occurrenceOn: '2026-11-17',
  startsAt: '2026-11-17T09:00:00Z',
  title: 'Visite, Apt 6',
  unit: { id: 'u6', reference: 'Apt 6' },
  attendeeNames: ['Sophie Delmas'],
  tenants: [],
});

const source = () =>
  planningStub({
    occurrences: vi.fn(() => Promise.resolve([visit])),
    tasks: vi.fn(() => Promise.resolve({ items: [planningTask({ dueOn: '2026-11-20' })], nextCursor: null })),
  });

function Inspections({ report }: AgendaExtraFlowProps) {
  useEffect(() => {
    report({ status: 'ready', truncated: false, items: [{ key: 'inspection:1', source: 'inspection', date: '2026-11-20', time: null, title: 'État des lieux de sortie', label: 'État des lieux', href: '/baux/etats-des-lieux/1', alert: false, detail: 'Apt 6, Léa Vidal' }] });
  }, [report]);
  return null;
}

const open = (planning = source(), search = '') => renderAgenda(<AgencyAgendaPage InspectionsFlow={Inspections} />, planning, { search, info: orgInfoStub() });

describe('agenda de l’agence', () => {
  it('ouvre la semaine de la planche avec heures, cartes, filtres et période', async () => {
    const planning = source();
    const { container } = open(planning);
    const card = await screen.findByRole('link', { name: /Visite, Apt 6/ });
    const week = screen.getByRole('region', { name: 'Semaine' });

    expect(screen.getByRole('radio', { name: 'Semaine' }).getAttribute('aria-checked')).toBe('true');
    expect(within(week).getAllByRole('columnheader')).toHaveLength(6);
    expect(within(week).getAllByRole('rowheader').map((header) => header.textContent)).toEqual(['Journée', '09:00', '10:00', '11:00', '14:00', '15:00', '16:00']);
    expect(card.closest('tr')?.querySelector('th')?.textContent).toBe('10:00');
    expect(card.textContent).toContain('Apt 6, Sophie Delmas');
    expect(screen.getByRole('link', { name: /État des lieux de sortie/ }).textContent).toContain('Apt 6, Léa Vidal');
    expect(screen.getByRole('link', { name: /Relancer le locataire/ })).toBeTruthy();
    expect(screen.getAllByText('Semaine du 16 au 20 novembre').length).toBeGreaterThan(0);
    for (const name of [/^Type/, /^Collaborateur/, /^Bien ou adresse/, /^Plus de filtres/, /Colonnes/]) expect(screen.getByRole('button', { name })).toBeTruthy();
    expect(screen.getByRole('link', { name: /Nouveau rendez-vous/ }).getAttribute('href')).toBe('/agenda/nouveau');
    expect(planning.occurrences).toHaveBeenCalledWith('2026-11-16', '2026-11-23');
    await expectNoA11yViolations(container);
  });

  it('ajoute le samedi quand un élément y tombe', async () => {
    vi.mocked(useInterventions).mockReturnValue(page([interventionFixture({ dueOn: '2026-11-21' })]));
    open();
    await screen.findByRole('link', { name: /Réparer la fuite/ });
    expect(within(screen.getByRole('region', { name: 'Semaine' })).getAllByRole('columnheader')).toHaveLength(7);
  });

  it('envoie la recherche et le type au serveur, et masque les tâches quand un type de rendez-vous est choisi', async () => {
    const planning = source();
    open(planning);
    await screen.findByRole('link', { name: /Relancer le locataire/ });
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher dans les rendez-vous' }), 'clés');
    await waitFor(() => { expect(planning.occurrences).toHaveBeenLastCalledWith('2026-11-16', '2026-11-23', { kind: null, collaborator: null, propertyId: null, unitId: null, q: 'clés', searchIn: 'all' }); }, { timeout: 4000 });
    expect(planning.tasks).toHaveBeenLastCalledWith(expect.objectContaining({ q: 'clés' }));

    await userEvent.click(screen.getByRole('button', { name: /^Type/ }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Visite' }));
    await waitFor(() => { expect(screen.queryByRole('link', { name: /Relancer le locataire/ })).toBeNull(); });
    expect(screen.getByText(/Les filtres s’appliquent aux rendez-vous/)).toBeTruthy();
  });

  it('garde les vues mois, jour et liste et la navigation de période', async () => {
    const planning = source();
    open(planning);
    await screen.findByRole('link', { name: /Visite, Apt 6/ });
    await userEvent.click(screen.getByRole('button', { name: 'Période suivante' }));
    await waitFor(() => { expect(planning.occurrences).toHaveBeenCalledWith('2026-11-23', '2026-11-30'); });
    await userEvent.click(screen.getByRole('button', { name: 'Aujourd’hui' }));
    await userEvent.click(screen.getByRole('radio', { name: 'Mois' }));
    await waitFor(() => { expect(planning.occurrences).toHaveBeenCalledWith('2026-10-26', '2026-12-07'); });
    expect(screen.queryByRole('button', { name: /Colonnes/ })).toBeNull();
    await userEvent.click(screen.getByRole('radio', { name: 'Liste' }));
    expect(await screen.findByRole('list', { name: 'Événements de la période' })).toBeTruthy();
    await userEvent.click(screen.getByRole('radio', { name: 'Jour' }));
    expect(screen.getByRole('heading', { level: 3, name: 'Mercredi 18 novembre 2026' })).toBeTruthy();
  });
});
