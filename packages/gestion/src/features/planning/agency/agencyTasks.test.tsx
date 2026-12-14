import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import * as api from '../api/fixtures';
import { planningUrl, renderTasks } from '../tasks/testing';
import { AgencyTasksPage } from './AgencyTasksPage';
import { readTaskCriteria } from './tasksCriteria';
import { AgencyTaskDetailPage, AgencyTaskFormPage } from './taskScreens';
import { agencyDoneTask, agencyTask, agencyTaskPage } from './testing';

const SLOW = { timeout: 4000 };
const listUrl = planningUrl('/tasks');
const route = (page: unknown = agencyTaskPage([agencyTask, agencyDoneTask], { total: 6 })) => ({ [`GET ${listUrl}`]: { body: page } });
const open = () => screen.findByRole('link', { name: 'Relancer le syndic' }, SLOW);

describe('tâches de l’agence', () => {
  it('reprend la planche : titre compté, onglets, colonnes, ligne et pied de liste', async () => {
    const { calls } = renderTasks(<AgencyTasksPage />, route());
    const row = (await open()).closest('tr') as HTMLElement;

    expect(screen.getByRole('heading', { level: 1 }).textContent).toBe('Tâches6');
    expect(screen.getAllByRole('tab').map((tab) => tab.textContent)).toEqual(['Mes tâches3', 'Toute l’équipe6', 'En retard0', 'Terminées1']);
    expect(screen.getAllByRole('columnheader').map((header) => header.textContent)).toEqual(['Sélectionner toutes les tâches ouvertes de la page', 'Tâche', 'Lié à', 'Échéance', 'Assignée à', 'Priorité', 'État', 'Actions']);
    expect(within(row).getByRole('link', { name: 'Louis Petit' }).getAttribute('href')).toContain(api.IDS.lease);
    expect(within(row).getByRole('link', { name: 'Apt 7' }).getAttribute('href')).toContain(api.IDS.unit);
    expect(within(row).getByRole('link', { name: 'Résidence des Lilas' })).toBeTruthy();
    expect(within(row).getByText('Alex Dupont')).toBeTruthy();
    expect(within(row).getByText('Urgente')).toBeTruthy();
    expect(within(row).getByText('À faire')).toBeTruthy();
    expect(within(row).getByText('En retard')).toBeTruthy();
    expect(screen.getByText('6 résultats')).toBeTruthy();
    expect(screen.getByText('Affichage de 1 à 2 sur 6')).toBeTruthy();
    expect(screen.getByRole('link', { name: /Nouvelle tâche/ }).getAttribute('href')).toBe('/taches/nouvelle');
    expect(calls[0]?.search.get('tab')).toBe('team');
    expect(calls[0]?.search.get('page')).toBe('1');
    expect(calls[0]?.search.get('per_page')).toBe('25');
    expect(calls[0]?.search.get('status')).toBeNull();
  });

  it('envoie onglet, recherche, priorité et état au serveur', async () => {
    const { calls } = renderTasks(<AgencyTasksPage />, route());
    await open();
    const last = () => calls.filter((call) => call.path === listUrl).at(-1)?.search;

    await userEvent.click(screen.getByRole('tab', { name: /Mes tâches/ }));
    await waitFor(() => { expect(last()?.get('tab')).toBe('mine'); });
    await userEvent.type(screen.getByRole('searchbox', { name: 'Rechercher une tâche' }), 'syndic');
    await waitFor(() => { expect(last()?.get('q')).toBe('syndic'); }, SLOW);
    expect(last()?.get('search_in')).toBe('all');
    await userEvent.click(screen.getByRole('button', { name: 'Priorité' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Urgente' }));
    await waitFor(() => { expect(last()?.get('priority')).toBe('urgent'); });
    await userEvent.keyboard('{Escape}');
    await userEvent.click(screen.getByRole('button', { name: 'Plus de filtres' }));
    await userEvent.click(await screen.findByRole('checkbox', { name: 'Annulées' }));
    await userEvent.click(screen.getByRole('checkbox', { name: 'En retard seulement' }));
    await waitFor(() => { expect(last()?.get('status')).toBe('cancelled'); });
    await waitFor(() => { expect(last()?.get('overdue')).toBe('true'); });
  });

  it('termine une tâche depuis le menu de ligne', async () => {
    const complete = planningUrl(`/tasks/${api.IDS.task}/complete`);
    const { callsTo } = renderTasks(<AgencyTasksPage />, { ...route(), [`POST ${complete}`]: { body: { data: { ...agencyTask, status: 'done' } } } });
    await open();

    await userEvent.click(screen.getByRole('button', { name: 'Plus d’actions, Relancer le syndic' }));
    await userEvent.click(await screen.findByRole('menuitem', { name: 'Terminer' }));
    await waitFor(() => { expect(callsTo('POST', complete)).toHaveLength(1); });
  });

  it('termine la sélection en une fois', async () => {
    const bulk = planningUrl('/tasks/bulk/complete');
    const { calls } = renderTasks(<AgencyTasksPage />, { ...route(), [`POST ${bulk}`]: { body: { data: { count: 1 } } } });
    await open();

    await userEvent.click(screen.getByRole('checkbox', { name: 'Sélectionner la tâche Relancer le syndic' }));
    const bar = screen.getByRole('region', { name: 'Actions groupées' });
    await userEvent.click(within(bar).getByRole('button', { name: 'Terminer' }));
    await userEvent.click(within(await screen.findByRole('dialog')).getByRole('button', { name: 'Terminer' }));
    await waitFor(() => { expect(calls.find((call) => call.path === bulk)?.body).toEqual({ ids: [api.IDS.task] }); });
  });

  it('n’offre ni création ni sélection au comptable', async () => {
    renderTasks(<AgencyTasksPage />, route(), { role: 'accountant' });
    await open();

    await waitFor(() => { expect(screen.queryByRole('link', { name: /Nouvelle tâche/ })).toBeNull(); });
    expect(screen.queryByRole('checkbox', { name: /Sélectionner/ })).toBeNull();
  });

  it('n’a aucune violation d’accessibilité', async () => {
    const { container } = renderTasks(<AgencyTasksPage />, route());
    await open();
    await expectNoA11yViolations(container);
  });

  it('écarte les valeurs illisibles d’une vue enregistrée', () => {
    expect(readTaskCriteria({ tab: 'nimporte', priority: 'urgent', overdue: 'oui', dueFrom: '2026-03-01' })).toMatchObject({ tab: 'team', priority: 'urgent', overdue: false, dueFrom: '2026-03-01' });
  });
});

describe('priorité d’une tâche de l’agence', () => {
  it('crée la tâche avec la priorité choisie', async () => {
    const { calls, push } = renderTasks(<AgencyTaskFormPage />, { [`POST ${listUrl}`]: { status: 201, body: { data: agencyTask } } });

    await userEvent.type(await screen.findByRole('textbox', { name: /^Titre/ }, SLOW), 'Appeler le plombier');
    await userEvent.click(screen.getByRole('combobox', { name: /^Priorité/ }));
    await userEvent.click(await screen.findByRole('option', { name: 'Urgente' }));
    await userEvent.click(screen.getByRole('button', { name: 'Créer la tâche' }));

    await waitFor(() => { expect(push).toHaveBeenCalled(); });
    expect(calls.find((call) => call.method === 'POST')?.body).toMatchObject({ title: 'Appeler le plombier', priority: 'urgent' });
  });

  it('reprend la priorité enregistrée à la modification et l’affiche sur la fiche', async () => {
    const one = planningUrl(`/tasks/${api.IDS.task}`);
    const { calls } = renderTasks(<AgencyTaskFormPage id={api.IDS.task} />, { [`GET ${one}`]: { body: { data: agencyTask } }, [`PATCH ${one}`]: { body: { data: agencyTask } } });
    await screen.findByRole('textbox', { name: /^Titre/ }, SLOW);
    await userEvent.click(screen.getByRole('button', { name: 'Enregistrer' }));

    await waitFor(() => { expect(calls.find((call) => call.method === 'PATCH')?.body).toMatchObject({ priority: 'urgent', lock_version: 1 }); });
  });

  it('montre la priorité sur la fiche', async () => {
    renderTasks(<AgencyTaskDetailPage id={api.IDS.task} />, { [`GET ${planningUrl(`/tasks/${api.IDS.task}`)}`]: { body: { data: agencyTask } } });

    expect(await screen.findByText('Priorité', {}, SLOW)).toBeTruthy();
    expect(screen.getByText('Urgente')).toBeTruthy();
  });
});
