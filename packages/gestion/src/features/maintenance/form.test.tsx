import { screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../test/axe';
import * as api from './api/responses.fixtures';
import { PendingNotice } from '../locataires';
import { InterventionFormPage } from './InterventionFormPage';
import { maintenanceUrl, renderMaintenance } from './testing';

const list = maintenanceUrl('/interventions');

async function fill(user: ReturnType<typeof userEvent.setup>) {
  await user.click(await screen.findByRole('combobox', { name: /^Bien concerné/ }));
  await user.click(await screen.findByRole('option', { name: new RegExp(api.LABELS.lot) }));
  await user.click(screen.getByRole('combobox', { name: /^Nature/ }));
  await user.click(await screen.findByRole('option', { name: 'Plomberie' }));
  await user.type(screen.getByLabelText('Sujet *'), 'Fuite sous l’évier');
  await user.type(screen.getByLabelText('Description *'), 'Le siphon goutte.');
}

describe('création d’une intervention', () => {
  it('crée avec une clé d’idempotence puis ouvre la fiche', async () => {
    const user = userEvent.setup();
    const { callsTo, push, container } = renderMaintenance(<InterventionFormPage />, { [`POST ${list}`]: { status: 201, body: api.reportedDetail } });
    await fill(user);
    await expectNoA11yViolations(container);
    await user.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(push).toHaveBeenCalledWith(`/interventions/${api.IDS.intervention}`); });
    const call = callsTo('POST', list)[0];
    expect(call?.headers.get('Idempotency-Key')).toMatch(/^[0-9a-f-]{36}$/);
    expect(call?.body).toMatchObject({ unit_id: api.IDS.unit, nature_term_id: api.IDS.nature, title: 'Fuite sous l’évier', priority: 'normal' });
  });

  it('réutilise la clé après une panne et refuse un formulaire incomplet sans appel', async () => {
    const user = userEvent.setup();
    let attempts = 0;
    const { callsTo } = renderMaintenance(<InterventionFormPage />, {
      [`POST ${list}`]: () => { attempts += 1; return attempts === 1 ? { status: 503, body: api.problemBody(503, 'service_unavailable', 'x') } : { status: 201, body: api.reportedDetail }; },
    });
    await user.click(await screen.findByRole('button', { name: 'Créer l’intervention' }));
    expect(await screen.findByText('Choisissez le bien concerné.')).toBeTruthy();
    expect(callsTo('POST', list)).toHaveLength(0);

    await fill(user);
    await user.click(screen.getByRole('button', { name: 'Créer l’intervention' }));
    expect(await screen.findByText(/momentanément indisponible/)).toBeTruthy();
    await user.click(screen.getByRole('button', { name: 'Créer l’intervention' }));
    await waitFor(() => { expect(callsTo('POST', list)).toHaveLength(2); });
    const keys = callsTo('POST', list).map((call) => call.headers.get('Idempotency-Key'));
    expect(keys[0]).toBe(keys[1]);
  });

  it('affiche l’erreur du serveur quand le lot n’a pas de mandat', async () => {
    const user = userEvent.setup();
    renderMaintenance(<InterventionFormPage />, { [`POST ${list}`]: { status: 422, body: api.problemBody(422, 'intervention_no_mandate', 'x') } });
    await fill(user);
    await user.click(screen.getByRole('button', { name: 'Créer l’intervention' }));
    expect(await screen.findByText('Aucun mandat de gestion ne couvre ce lot : l’intervention ne peut pas être engagée.')).toBeTruthy();
  });
});

const photo = (name: string, type = 'image/jpeg') => new File(['x'], name, { type });
const fileUrl = (id: string) => maintenanceUrl(`/interventions/${id}/files`);
const stored = { status: 201, body: { data: { id: api.IDS.file, intervention_id: api.IDS.intervention, kind: 'photo_before', uploaded_by_kind: 'team', visible_to_owner: false, visible_to_tenant: false, created_at: null } } };

describe('étapes, compteur et photos', () => {
  afterEach(() => { vi.restoreAllMocks(); });

  it('compte les champs obligatoires remplis et avance l’étape quand ils le sont tous', async () => {
    const user = userEvent.setup();
    renderMaintenance(<InterventionFormPage />, {});
    expect(await screen.findByText('1 champ obligatoire sur 5 remplis')).toBeTruthy();
    const steps = screen.getByRole('list', { name: 'Étapes de la création' });
    expect(within(steps).getByText('Intervention').closest('li')?.getAttribute('aria-current')).toBe('step');

    await fill(user);

    expect(screen.getByText('5 champs obligatoires sur 5 remplis')).toBeTruthy();
    expect(within(steps).getByText('Photos').closest('li')?.getAttribute('aria-current')).toBe('step');
  });

  it('annule vers la liste des interventions', async () => {
    const user = userEvent.setup();
    const { push } = renderMaintenance(<InterventionFormPage />, {});
    await user.click(await screen.findByRole('button', { name: 'Annuler' }));
    expect(push).toHaveBeenCalledWith('/interventions');
  });

  it('envoie les photos choisies comme photos avant travaux sur l’intervention créée', async () => {
    const user = userEvent.setup();
    const sets = vi.spyOn(FormData.prototype, 'set');
    const { callsTo } = renderMaintenance(<InterventionFormPage />, { [`POST ${list}`]: { status: 201, body: api.reportedDetail }, [`POST ${fileUrl(api.IDS.intervention)}`]: stored });
    await fill(user);
    await user.upload(screen.getByLabelText('Photos'), photo('evier.jpg'));
    expect(within(screen.getByRole('list', { name: 'Photos ajoutées' })).getByText('evier.jpg')).toBeTruthy();

    await user.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(callsTo('POST', fileUrl(api.IDS.intervention))).toHaveLength(1); });
    const fields = new Map(sets.mock.calls.map(([name, value]) => [name, value]));
    expect(fields.get('kind')).toBe('photo_before');
    expect(fields.get('visible_to_owner')).toBe('0');
    expect(fields.get('visible_to_tenant')).toBe('0');
    expect(fields.get('file')).toBeInstanceOf(File);
  });

  it('retire une photo avant l’envoi et refuse un format non accepté', async () => {
    const user = userEvent.setup({ applyAccept: false });
    const { callsTo } = renderMaintenance(<InterventionFormPage />, { [`POST ${list}`]: { status: 201, body: api.reportedDetail } });
    await fill(user);
    await user.upload(screen.getByLabelText('Photos'), photo('evier.jpg'));
    await user.upload(screen.getByLabelText('Photos'), photo('plan.pdf', 'application/pdf'));
    expect(screen.getByText('Format non accepté : choisissez une photo JPEG ou PNG.')).toBeTruthy();
    await user.click(screen.getByRole('button', { name: 'Retirer la photo evier.jpg' }));
    expect(screen.queryByRole('list', { name: 'Photos ajoutées' })).toBeNull();

    await user.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(callsTo('POST', list)).toHaveLength(1); });
    expect(callsTo('POST', fileUrl(api.IDS.intervention))).toHaveLength(0);
  });

  it('ouvre quand même la fiche si une photo échoue, en prévenant', async () => {
    const user = userEvent.setup();
    const { push } = renderMaintenance(<InterventionFormPage />, {
      [`POST ${list}`]: { status: 201, body: api.reportedDetail },
      [`POST ${fileUrl(api.IDS.intervention)}`]: { status: 503, body: api.problemBody(503, 'service_unavailable', 'x') },
    });
    await fill(user);
    await user.upload(screen.getByLabelText('Photos'), photo('evier.jpg'));
    await user.click(screen.getByRole('button', { name: 'Créer l’intervention' }));

    await waitFor(() => { expect(push).toHaveBeenCalledWith(`/interventions/${api.IDS.intervention}`); });

    renderMaintenance(<PendingNotice />, {});
    expect(await screen.findByText('Photos non ajoutées : evier.jpg. Ajoutez-les depuis la fiche.')).toBeTruthy();
  });
});
