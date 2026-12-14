import { cleanup, screen, waitFor } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it } from 'vitest';
import { createApiBiensSource } from '../../api/apiSource';
import * as api from '../../api/responses.fixtures';
import { org, readRoutes } from '../../api/support';
import { mockApi } from '../../api/testing';
import type { MandatEnvironment } from '../../environment';
import { LotForm } from '../../screens/lots/LotForm';
import { renderBiens } from '../../testing/harness';

afterEach(cleanup);

const building = { rooms: 2, has_elevator: true, building_floors: 5, heating_mode: 'individual', heating_energy: 'geothermal', builtYear: 1974 };
const unit = { ...api.unitDetail, characteristics: building };

function edit(mandat?: MandatEnvironment) {
  const mock = mockApi({
    ...readRoutes(),
    [`GET ${org(`/units/${api.IDS.unit}`)}`]: { body: api.detail(unit) },
    [`GET ${org('/leases')}`]: { body: api.pageOf('/leases', []) },
    [`GET ${org(`/units/${api.IDS.unit}/ownerships`)}`]: { body: { data: [api.ownership] } },
    [`PATCH ${org(`/units/${api.IDS.unit}`)}`]: { body: api.detail(unit) },
  });
  const source = createApiBiensSource({ client: mock.client, organizationId: api.IDS.org });
  return { ...renderBiens(<LotForm id={api.IDS.unit} />, { source, ...(mandat ? { mandat } : {}) }), ...mock };
}

const save = async (view: ReturnType<typeof edit>) => {
  await userEvent.click(screen.getByRole('button', { name: 'Enregistrer les modifications' }));
  await waitFor(() => { expect(view.push).toHaveBeenCalled(); });
  return view.callsTo('PATCH', org(`/units/${api.IDS.unit}`))[0]?.body as { characteristics: Record<string, unknown> };
};

describe('caractéristiques d’immeuble dans le formulaire de lot', () => {
  it('propose à l’agence les étages et le chauffage lus, et renvoie les modifications', async () => {
    const view = edit({});
    const floors = await screen.findByRole<HTMLInputElement>('textbox', { name: 'Étages de l’immeuble' });
    expect(floors.value).toBe('5');
    expect(screen.getByRole('combobox', { name: /Mode de chauffage/ }).textContent).toContain('Individuel');
    expect(screen.getByRole('combobox', { name: /Énergie de chauffage/ }).textContent).toContain('geothermal');

    await userEvent.clear(floors);
    await userEvent.type(floors, '6');
    await userEvent.click(screen.getByRole('combobox', { name: /Mode de chauffage/ }));
    await userEvent.click(await screen.findByRole('option', { name: 'Collectif' }));

    const body = await save(view);
    expect(body.characteristics).toEqual({ ...building, building_floors: 6, heating_mode: 'collective' });
  });

  it('retire une caractéristique vidée', async () => {
    const view = edit({});
    await userEvent.clear(await screen.findByRole('textbox', { name: 'Étages de l’immeuble' }));
    const body = await save(view);
    expect(body.characteristics).not.toHaveProperty('building_floors');
  });

  it('ne montre pas ces champs hors agence et conserve les valeurs', async () => {
    const view = edit();
    await screen.findByRole('textbox', { name: 'Nom du lot *' });
    expect(screen.queryByRole('textbox', { name: 'Étages de l’immeuble' })).toBeNull();
    const body = await save(view);
    expect(body.characteristics).toEqual(building);
  });
});
