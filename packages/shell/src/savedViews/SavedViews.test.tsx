import { createApiClient } from '@eguardimmo/api';
import { QueryClient, QueryClientProvider } from '@tanstack/react-query';
import { render, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../test/axe';
import { API_URL, stubApi } from '../notifications/api/testing';
import { SavedViewsProvider } from './context';
import { SavedViews } from './SavedViews';

const ORG = '01934f6e-0000-7000-8000-000000000001';
const PATH = `/api/v1/org/${ORG}/saved-views`;
const MINE = { id: 'v-1', screen: 'impayes', name: 'Plus de 30 jours', filters: { age_min: 31 }, is_shared: false, can_edit: true };
const SHARED = { id: 'v-2', screen: 'impayes', name: 'Parc Lyon', filters: [], is_shared: true, can_edit: false };

function renderViews(onApply = vi.fn()) {
  const queryClient = new QueryClient({ defaultOptions: { queries: { retry: false }, mutations: { retry: false } } });
  const view = render(
    <QueryClientProvider client={queryClient}>
      <SavedViewsProvider client={createApiClient({ baseUrl: API_URL })} organizationId={ORG}>
        <SavedViews screen="impayes" filters={{ age_min: 61 }} onApply={onApply} />
      </SavedViewsProvider>
    </QueryClientProvider>,
  );
  return { ...view, onApply };
}

afterEach(() => { vi.unstubAllGlobals(); });

describe('vues enregistrées', () => {
  it('liste les vues de l’écran et applique leurs filtres', async () => {
    const user = userEvent.setup();
    const api = stubApi({ [`GET ${PATH}`]: { body: { data: [MINE, SHARED] } } });
    const { onApply } = renderViews();
    await user.click(await screen.findByRole('button', { name: 'Mes vues (2)' }));
    const panel = screen.getByRole('dialog', { name: 'Vues enregistrées' });
    expect(api.callsTo('GET', PATH)[0]?.search.get('screen')).toBe('impayes');
    expect(within(panel).queryByRole('button', { name: 'Supprimer la vue Parc Lyon' })).toBeNull();
    await expectNoA11yViolations(panel);
    await user.click(within(panel).getByRole('button', { name: 'Plus de 30 jours' }));
    expect(onApply).toHaveBeenCalledWith({ age_min: 31 });
  });

  it('enregistre la vue en cours, partagée avec l’agence', async () => {
    const user = userEvent.setup();
    const api = stubApi({
      [`GET ${PATH}`]: { body: { data: [] } },
      [`POST ${PATH}`]: { status: 201, body: { data: MINE } },
    });
    renderViews();
    await user.click(screen.getByRole('button', { name: 'Enregistrer cette vue' }));
    const dialog = screen.getByRole('dialog', { name: 'Enregistrer cette vue' });
    await user.type(within(dialog).getByRole('textbox', { name: 'Nom de la vue' }), ' Retards ');
    await user.click(within(dialog).getByRole('checkbox', { name: 'Partager avec toute l’agence' }));
    await user.click(within(dialog).getByRole('button', { name: 'Enregistrer' }));
    await waitFor(() => { expect(screen.queryByRole('dialog')).toBeNull(); });
    expect(api.callsTo('POST', PATH)[0]?.body).toEqual({ screen: 'impayes', name: 'Retards', filters: { age_min: 61 }, is_shared: true });
  });

  it('montre le refus du serveur sans fermer le dialogue', async () => {
    const user = userEvent.setup();
    stubApi({
      [`GET ${PATH}`]: { body: { data: [] } },
      [`POST ${PATH}`]: { status: 409, body: { code: 'saved_view_name_taken', detail: 'Une vue porte déjà ce nom sur cet écran.' } },
    });
    renderViews();
    await user.click(screen.getByRole('button', { name: 'Enregistrer cette vue' }));
    await user.type(screen.getByRole('textbox', { name: 'Nom de la vue' }), 'Retards');
    await user.click(screen.getByRole('button', { name: 'Enregistrer' }));
    expect(await screen.findByText('Une vue porte déjà ce nom sur cet écran.')).toBeTruthy();
    expect(screen.getByRole('dialog', { name: 'Enregistrer cette vue' })).toBeTruthy();
  });

  it('met à jour puis supprime une vue après confirmation', async () => {
    const user = userEvent.setup();
    const api = stubApi({
      [`GET ${PATH}`]: { body: { data: [MINE] } },
      [`PATCH ${PATH}/v-1`]: { body: { data: MINE } },
      [`DELETE ${PATH}/v-1`]: { body: {} },
    });
    renderViews();
    await user.click(await screen.findByRole('button', { name: 'Mes vues (1)' }));
    await user.click(screen.getByRole('button', { name: 'Mettre à jour la vue Plus de 30 jours' }));
    await waitFor(() => { expect(api.callsTo('PATCH', `${PATH}/v-1`)[0]?.body).toEqual({ filters: { age_min: 61 } }); });
    await user.click(screen.getByRole('button', { name: 'Supprimer la vue Plus de 30 jours' }));
    expect(api.callsTo('DELETE', `${PATH}/v-1`)).toHaveLength(0);
    await user.click(within(screen.getByRole('dialog', { name: 'Supprimer la vue' })).getByRole('button', { name: 'Supprimer' }));
    await waitFor(() => { expect(api.callsTo('DELETE', `${PATH}/v-1`)).toHaveLength(1); });
  });

  it('dit que les vues sont indisponibles et permet de réessayer', async () => {
    const user = userEvent.setup();
    const api = stubApi({ [`GET ${PATH}`]: { status: 500, body: {} } });
    renderViews();
    await user.click(await screen.findByRole('button', { name: 'Vues indisponibles, réessayer' }));
    await waitFor(() => { expect(api.callsTo('GET', PATH).length).toBeGreaterThan(1); });
  });

  it('ne rend rien sans source de vues', () => {
    const { container } = render(<SavedViews screen="impayes" filters={{}} onApply={vi.fn()} />);
    expect(container.textContent).toBe('');
  });
});
