'use client';

import { ApiError, ApiUnreachableError } from '@eguardimmo/api';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { Bookmark, BookmarkPlus, RefreshCw, Trash2 } from 'lucide-react';
import { useState } from 'react';
import { Alert, Button, ConfirmDialog, Icon, IconButton, Popover, PopoverContent, PopoverTrigger, Tooltip } from '@eguardimmo/ui';
import { useSavedViewsApi } from './context';
import type { SavedViewsApi } from './context';
import type { SavedView, SavedViewFilters, SavedViewScreen } from './model';
import { createSavedView, deleteSavedView, listSavedViews, updateSavedViewFilters } from './requests';
import { SaveViewDialog } from './SaveViewDialog';

export interface SavedViewsProps {
  screen: SavedViewScreen;
  filters: SavedViewFilters;
  onApply: (filters: SavedViewFilters) => void;
}

export function SavedViews(props: SavedViewsProps) {
  const api = useSavedViewsApi();
  return api ? <SavedViewsControls {...props} api={api} /> : null;
}

function messageOf(error: unknown): string | null {
  if (error === null) return null;
  return error instanceof ApiError || error instanceof ApiUnreachableError ? error.message : 'La réponse du serveur est illisible.';
}

function SavedViewsControls({ screen, filters, onApply, api }: SavedViewsProps & { api: SavedViewsApi }) {
  const { client, organizationId } = api;
  const queryClient = useQueryClient();
  const queryKey = ['saved-views', organizationId, screen];
  const views = useQuery({ queryKey, queryFn: () => listSavedViews(client, organizationId, screen), retry: false });
  const [listOpen, setListOpen] = useState(false);
  const [saveOpen, setSaveOpen] = useState(false);
  const [deleting, setDeleting] = useState<SavedView | null>(null);
  const refresh = () => queryClient.invalidateQueries({ queryKey });

  const create = useMutation({
    mutationFn: (input: { name: string; isShared: boolean }) => createSavedView(client, organizationId, { screen, filters, ...input }),
    onSuccess: async () => {
      setSaveOpen(false);
      await refresh();
    },
  });
  const update = useMutation({
    mutationFn: (id: string) => updateSavedViewFilters(client, organizationId, id, filters),
    onSuccess: refresh,
  });
  const remove = useMutation({
    mutationFn: (id: string) => deleteSavedView(client, organizationId, id),
    onSettled: async () => {
      setDeleting(null);
      await refresh();
    },
  });

  const list = views.data ?? [];
  const actionError = messageOf(update.error) ?? messageOf(remove.error);

  return (
    <span className="inline-flex flex-wrap items-center gap-2">
      {views.isError ? (
        <Button variant="ghost" size="sm" onClick={() => { void views.refetch(); }} className="text-fg-danger!">
          <Icon icon={RefreshCw} />
          Vues indisponibles, réessayer
        </Button>
      ) : null}
      {list.length > 0 ? (
        <Popover
          open={listOpen}
          onOpenChange={(open) => {
            setListOpen(open);
            if (open) {
              update.reset();
              remove.reset();
            }
          }}
        >
          <PopoverTrigger asChild>
            <Button variant="ghost" size="sm">
              <Icon icon={Bookmark} />
              {`Mes vues (${String(list.length)})`}
            </Button>
          </PopoverTrigger>
          <PopoverContent aria-label="Vues enregistrées" className="w-80 gap-1 p-2">
            {actionError ? <Alert tone="danger">{actionError}</Alert> : null}
            <ul className="flex min-h-0 flex-col overflow-y-auto">
              {list.map((view) => (
                <li key={view.id} className="flex items-center gap-1">
                  <Button
                    variant="ghost"
                    size="sm"
                    className="min-w-0 flex-1 justify-start!"
                    onClick={() => {
                      onApply(view.filters);
                      setListOpen(false);
                    }}
                  >
                    <span className="truncate">{view.name}</span>
                    {view.isShared ? <span className="shrink-0 text-caption font-normal text-fg-subtle">Partagée</span> : null}
                  </Button>
                  {view.canEdit ? (
                    <>
                      <Tooltip content="Remplacer par les filtres en cours">
                        <IconButton label={`Mettre à jour la vue ${view.name}`} icon={RefreshCw} disabled={update.isPending} onClick={() => { update.mutate(view.id); }} />
                      </Tooltip>
                      <Tooltip content="Supprimer la vue">
                        <IconButton
                          label={`Supprimer la vue ${view.name}`}
                          icon={Trash2}
                          onClick={() => {
                            setListOpen(false);
                            setDeleting(view);
                          }}
                        />
                      </Tooltip>
                    </>
                  ) : null}
                </li>
              ))}
            </ul>
          </PopoverContent>
        </Popover>
      ) : null}
      <Button
        variant="ghost"
        size="sm"
        onClick={() => {
          create.reset();
          setSaveOpen(true);
        }}
      >
        <Icon icon={BookmarkPlus} />
        Enregistrer cette vue
      </Button>
      {remove.isError ? <span role="alert" className="text-caption font-medium text-fg-danger">{messageOf(remove.error)}</span> : null}
      <SaveViewDialog
        open={saveOpen}
        onOpenChange={setSaveOpen}
        saving={create.isPending}
        error={messageOf(create.error)}
        onSave={(name, isShared) => { create.mutate({ name, isShared }); }}
      />
      <ConfirmDialog
        open={deleting !== null}
        onOpenChange={(open) => {
          if (!open) setDeleting(null);
        }}
        title="Supprimer la vue"
        description={deleting ? `La vue « ${deleting.name} » ne sera plus proposée${deleting.isShared ? ' à l’agence' : ''}.` : ''}
        confirmLabel="Supprimer"
        tone="danger"
        loading={remove.isPending}
        onConfirm={() => {
          if (deleting) remove.mutate(deleting.id);
        }}
      />
    </span>
  );
}
