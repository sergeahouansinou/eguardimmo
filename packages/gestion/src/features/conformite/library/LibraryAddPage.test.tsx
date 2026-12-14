import { fireEvent, screen, waitFor, within } from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import { describe, expect, it, vi } from 'vitest';
import { expectNoA11yViolations } from '../../../../test/axe';
import { uploadedPart } from '../api/testing';
import * as api from './api/responses.fixtures';
import { LibraryAddPage } from './LibraryAddPage';
import { libraryUrl, pdf, renderLibrary } from './testing';

const mandateOptions = [{ value: api.IDS.mandate, label: 'M-2026-0012 · Famille Dupont' }];
const renderAdd = (routes: Parameters<typeof renderLibrary>[1] = {}, role: 'owner' | 'manager' | 'accountant' = 'manager') =>
  renderLibrary(<LibraryAddPage mandateOptions={mandateOptions} />, routes, { role });

async function choose(name: RegExp, option: string | RegExp) {
  await userEvent.click(screen.getByRole('combobox', { name }));
  await userEvent.click(await screen.findByRole('option', { name: option }));
}
const submit = () => userEvent.click(screen.getByRole('button', { name: 'Déposer le document' }));

describe('ajout dans la bibliothèque', () => {
  it('bloque le dépôt tant que fichier et nature manquent, sans appel réseau', async () => {
    const { callsTo, container } = renderAdd();
    await submit();

    expect(await screen.findByText('Choisissez le fichier à déposer.')).toBeTruthy();
    expect(screen.getByText('Choisissez la catégorie du document.')).toBeTruthy();
    expect(callsTo('POST', libraryUrl())).toHaveLength(0);
    await expectNoA11yViolations(container);
  });

  it('dépose un mandat rattaché à son mandat puis retourne à la liste', async () => {
    const { callsTo, push } = renderAdd({ [`POST ${libraryUrl()}`]: { status: 201, body: { data: api.mandateEntry } } });

    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf('Mandat Dupont.pdf'));
    await choose(/^Catégorie/, 'Mandat');
    expect(screen.queryByRole('combobox', { name: /^Concerne/ })).toBeNull();
    await choose(/^Mandat \*/, /M-2026-0012/);
    await userEvent.type(screen.getByLabelText(/^Nom affiché/), 'Mandat Dupont');
    await userEvent.type(screen.getByLabelText(/^Conserver jusqu’au/), '2036-11-18');
    await submit();

    await waitFor(() => { expect(callsTo('POST', libraryUrl())).toHaveLength(1); });
    const form = callsTo('POST', libraryUrl())[0]?.form ?? null;
    expect(Object.fromEntries([...(form?.entries() ?? [])].filter(([key]) => key !== 'file'))).toEqual({
      kind: 'mandate',
      subject_type: 'mandate',
      subject_id: api.IDS.mandate,
      display_name: 'Mandat Dupont',
      retention_until: '2036-11-18',
    });
    expect(uploadedPart(form)).toMatchObject({ name: 'Mandat Dupont.pdf', type: 'application/pdf' });
    await waitFor(() => { expect(push).toHaveBeenCalledWith('/documents'); });
  });

  it('transmet la description et la nouvelle catégorie Devis, en gardant l’objet choisi', async () => {
    const { callsTo } = renderAdd({ [`POST ${libraryUrl()}`]: { status: 201, body: { data: api.mandateEntry } } });
    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf('Devis.pdf'));
    await choose(/^Rattaché à/, 'Agence');
    await choose(/^Catégorie/, 'Devis');
    await userEvent.type(screen.getByLabelText(/^Description/), '  Fuite sous l’évier  ');
    await submit();

    await waitFor(() => { expect(callsTo('POST', libraryUrl())).toHaveLength(1); });
    const form = callsTo('POST', libraryUrl())[0]?.form;
    expect(form?.get('kind')).toBe('quote');
    expect(form?.get('subject_type')).toBe('organization');
    expect(form?.get('description')).toBe('Fuite sous l’évier');
  });

  it('rattache un document à un mandant proposé par le portefeuille', async () => {
    const { callsTo } = renderLibrary(
      <LibraryAddPage mandantOptions={[{ value: api.IDS.mandate, label: 'Famille Dupont' }]} />,
      { [`POST ${libraryUrl()}`]: { status: 201, body: { data: api.mandateEntry } } },
      { role: 'manager' },
    );
    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf());
    await choose(/^Rattaché à/, 'Mandant');
    await choose(/^Mandant \*/, 'Famille Dupont');
    await choose(/^Catégorie/, 'Autre');
    await submit();

    await waitFor(() => { expect(callsTo('POST', libraryUrl())).toHaveLength(1); });
    const form = callsTo('POST', libraryUrl())[0]?.form;
    expect(form?.get('subject_type')).toBe('party');
    expect(form?.get('subject_id')).toBe(api.IDS.mandate);
  });

  it('annonce le dépôt interne sans bascule de partage et les limites réelles', () => {
    renderAdd();
    expect(screen.getByRole('region', { name: 'Partage' }).textContent).toContain('visible par l’équipe de l’agence seulement');
    expect(screen.queryByRole('switch')).toBeNull();
    expect(screen.queryByRole('option', { name: 'Mandant' })).toBeNull();
    expect(screen.getByText(/10 Mo/)).toBeTruthy();
  });

  it('dépose une photo sans objet avec le seul fichier et la nature', async () => {
    const { callsTo } = renderAdd({ [`POST ${libraryUrl()}`]: { status: 201, body: { data: api.photoInfected } } });
    await userEvent.upload(screen.getByLabelText('Fichier *'), new File(['jpg'], 'facade.jpg', { type: 'image/jpeg' }));
    await choose(/^Catégorie/, 'Photo');
    await submit();

    await waitFor(() => { expect(callsTo('POST', libraryUrl())).toHaveLength(1); });
    expect([...(callsTo('POST', libraryUrl())[0]?.form?.keys() ?? [])]).toEqual(['file', 'kind']);
  });

  it('refuse sur place un fichier d’un type interdit et ne le transmet pas', async () => {
    const { callsTo } = renderAdd();
    await userEvent.upload(screen.getByLabelText('Fichier *'), new File(['PK'], 'archive.zip', { type: 'application/zip' }), { applyAccept: false });

    expect((await screen.findAllByRole('alert')).some((alert) => alert.textContent.includes('Ce type de fichier n’est pas accepté'))).toBe(true);
    expect(screen.queryByTestId('file-name')).toBeNull();
    expect(callsTo('POST', libraryUrl())).toHaveLength(0);
  });

  it('affiche library_kind_subject_mismatch sur le champ objet sans quitter la page', async () => {
    const { push, callsTo } = renderAdd({ [`POST ${libraryUrl()}`]: { status: 422, body: api.problemMismatch } });
    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf());
    await choose(/^Catégorie/, 'Autre');
    await choose(/^Rattaché à/, 'Agence');
    await submit();

    expect((await screen.findByRole('alert')).textContent).toContain('un mandat pour un mandat, un bail pour un bail');
    expect(callsTo('POST', libraryUrl())).toHaveLength(1);
    expect(push).not.toHaveBeenCalled();
  });

  it('affiche le refus de contenu du serveur sur le champ fichier', async () => {
    renderAdd({ [`POST ${libraryUrl()}`]: { status: 422, body: api.problemFileRefused } });
    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf());
    await choose(/^Catégorie/, 'Autre');
    await submit();

    expect(await screen.findByText('Ce fichier contient du code exécutable.')).toBeTruthy();
  });

  it('affiche l’erreur serveur de la date de conservation', async () => {
    renderAdd({ [`POST ${libraryUrl()}`]: { status: 422, body: api.problemRetention } });
    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf());
    await choose(/^Catégorie/, 'Autre');
    await submit();

    expect(await screen.findByText(/postérieure à aujourd’hui \(AAAA-MM-JJ\)/)).toBeTruthy();
  });

  it('renvoie un document avec date de validité vers la conformité et bloque le dépôt', async () => {
    const { callsTo } = renderAdd();
    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf('DPE.pdf'));
    await choose(/^Catégorie/, 'Diagnostic');
    await userEvent.click(screen.getByRole('checkbox', { name: /date de validité/ }));

    const alert = await screen.findByText('À déposer comme pièce de conformité');
    expect(within(alert.closest('[role]') ?? document.body).getByRole('link', { name: 'Ajouter une pièce de conformité' }).getAttribute('href')).toBe('/conformite');
    expect(screen.getByRole('button', { name: 'Déposer le document' }).hasAttribute('disabled')).toBe(true);
    expect(callsTo('POST', libraryUrl())).toHaveLength(0);
  });

  it('liste les pièces produites ailleurs avec leurs liens', () => {
    renderAdd();
    expect(screen.getByRole('link', { name: 'Quittances de loyer' }).getAttribute('href')).toBe('/finances/loyers/quittances');
    expect(screen.getByRole('link', { name: 'Devis' }).getAttribute('href')).toBe('/devis');
  });

  it('désactive le dépôt pour le comptable', () => {
    renderAdd({}, 'accountant');
    expect(screen.getByText('Votre rôle ne permet pas de déposer un document.')).toBeTruthy();
    expect(screen.getByRole('button', { name: 'Déposer le document' }).hasAttribute('disabled')).toBe(true);
  });
});

const names = (): string[] => screen.queryAllByTestId('file-name').map((node) => node.textContent);
const second = (name = 'Devis.pdf'): File => new File(['%PDF-1.4 b'], name, { type: 'application/pdf' });

describe('zone de dépôt', () => {
  it('dépose le fichier glissé sur la zone et le retire à la demande', async () => {
    renderAdd();
    const zone = screen.getByText('Déposer le fichier ici').parentElement;
    if (!zone) throw new Error('zone absente');

    fireEvent.drop(zone, { dataTransfer: { files: [pdf('Devis plomberie Studio 4.pdf')] } });

    expect(names()).toEqual(['Devis plomberie Studio 4.pdf']);
    expect(screen.getByText(/· prêt/).textContent).toBe('13 o · prêt');
    await userEvent.click(screen.getByRole('button', { name: 'Retirer le fichier Devis plomberie Studio 4.pdf' }));
    expect(names()).toEqual([]);
  });

  it('refuse un fichier glissé d’un type interdit', async () => {
    renderAdd();
    const zone = screen.getByText('Déposer le fichier ici').parentElement;
    if (!zone) throw new Error('zone absente');

    fireEvent.drop(zone, { dataTransfer: { files: [new File(['PK'], 'archive.zip', { type: 'application/zip' })] } });

    expect((await screen.findAllByRole('alert')).some((alert) => alert.textContent.includes('Ce type de fichier n’est pas accepté'))).toBe(true);
    expect(names()).toEqual([]);
  });

  it('ne garde qu’un fichier tant que « Glisser plusieurs fichiers » n’est pas activé', async () => {
    renderAdd();
    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf('A.pdf'));
    await userEvent.upload(screen.getByLabelText('Fichier *'), second('B.pdf'));

    expect(names()).toEqual(['B.pdf']);
    expect(screen.getByLabelText('Fichier *').hasAttribute('multiple')).toBe(false);
  });
});

describe('dépôt de plusieurs fichiers', () => {
  const enableMultiple = () => userEvent.click(screen.getByRole('button', { name: 'Glisser plusieurs fichiers' }));

  it('dépose un document par fichier avec la même catégorie, sans nom affiché commun', async () => {
    const { callsTo, push } = renderAdd({ [`POST ${libraryUrl()}`]: { status: 201, body: { data: api.photoInfected } } });
    await enableMultiple();
    expect(screen.getByText('Déposer les fichiers ici')).toBeTruthy();
    await userEvent.upload(screen.getByLabelText('Fichier *'), [pdf('A.pdf'), second('B.pdf')]);
    expect(names()).toEqual(['A.pdf', 'B.pdf']);
    expect(screen.getByLabelText(/^Nom affiché/).hasAttribute('disabled')).toBe(true);
    await choose(/^Catégorie/, 'Photo');
    await submit();

    await waitFor(() => { expect(callsTo('POST', libraryUrl())).toHaveLength(2); });
    const parts = callsTo('POST', libraryUrl()).map((call) => ({ kind: call.form?.get('kind'), name: uploadedPart(call.form)?.name, displayName: call.form?.get('display_name') }));
    expect(parts).toEqual([
      { kind: 'photo', name: 'A.pdf', displayName: null },
      { kind: 'photo', name: 'B.pdf', displayName: null },
    ]);
    await waitFor(() => { expect(push).toHaveBeenCalledWith('/documents'); });
  });

  it('signale le fichier refusé, garde seulement les fichiers non déposés et ne quitte pas la page', async () => {
    let calls = 0;
    const { push } = renderAdd({
      [`POST ${libraryUrl()}`]: () => {
        calls += 1;
        return calls === 1 ? { status: 201, body: { data: api.photoInfected } } : { status: 422, body: api.problemFileRefused };
      },
    });
    await enableMultiple();
    await userEvent.upload(screen.getByLabelText('Fichier *'), [pdf('A.pdf'), second('B.pdf'), second('C.pdf')]);
    await choose(/^Catégorie/, 'Autre');
    await submit();

    expect((await screen.findByRole('alert')).textContent).toContain('1 sur 3 déposés. « B.pdf » n’a pas été déposé : Ce fichier contient du code exécutable.');
    expect(names()).toEqual(['B.pdf', 'C.pdf']);
    expect(calls).toBe(2);
    expect(push).not.toHaveBeenCalled();
  });

  it('n’ajoute pas deux fois le même fichier', async () => {
    renderAdd();
    await enableMultiple();
    const same = pdf('A.pdf');
    await userEvent.upload(screen.getByLabelText('Fichier *'), same);
    await userEvent.upload(screen.getByLabelText('Fichier *'), same);
    await userEvent.upload(screen.getByLabelText('Fichier *'), second('B.pdf'));

    expect(names()).toEqual(['A.pdf', 'B.pdf']);
  });

  it('revient à un seul fichier quand on désactive le mode', async () => {
    renderAdd();
    await enableMultiple();
    await userEvent.upload(screen.getByLabelText('Fichier *'), [pdf('A.pdf'), second('B.pdf')]);
    await enableMultiple();

    expect(names()).toEqual(['A.pdf']);
    expect(screen.getByLabelText(/^Nom affiché/).hasAttribute('disabled')).toBe(false);
  });
});

describe('repères du formulaire', () => {
  it('compte les champs obligatoires remplis au fil de la saisie', async () => {
    renderAdd();
    expect(screen.getByRole('status').textContent).toBe('0 champ obligatoire sur 2 remplis');

    await userEvent.upload(screen.getByLabelText('Fichier *'), pdf());
    expect(screen.getByRole('status').textContent).toBe('1 champ obligatoire sur 2 remplis');

    await choose(/^Catégorie/, 'Mandat');
    expect(screen.getByRole('status').textContent).toBe('2 champs obligatoires sur 3 remplis');
    await choose(/^Mandat \*/, /M-2026-0012/);
    expect(screen.getByRole('status').textContent).toBe('3 champs obligatoires sur 3 remplis');
  });

  it('propose d’aller à chaque section et y fait défiler la page', async () => {
    const scrollIntoView = vi.fn();
    Element.prototype.scrollIntoView = scrollIntoView;
    renderAdd();
    const nav = screen.getByRole('navigation', { name: 'Sections du formulaire' });

    await userEvent.click(within(nav).getByRole('button', { name: 'Rattachement' }));

    expect(scrollIntoView).toHaveBeenCalledTimes(1);
    expect(scrollIntoView.mock.contexts[0]).toBe(document.getElementById('library-subject'));
    expect(within(nav).getAllByRole('button').map((button) => button.textContent)).toEqual(['Fichier', 'Rattachement', 'Conservation', 'Partage']);
  });

  it('nomme le rattachement Bien et la catégorie comme la planche', async () => {
    renderAdd();
    await choose(/^Rattaché à/, 'Bien');

    expect(screen.getByRole('combobox', { name: /^Bien \*/ })).toBeTruthy();
    expect(screen.getByRole('combobox', { name: /^Catégorie \*/ })).toBeTruthy();
    expect(screen.getByPlaceholderText('Ex. : Devis plomberie, Studio 4')).toBeTruthy();
  });
});
