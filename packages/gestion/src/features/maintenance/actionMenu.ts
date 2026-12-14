import type { ActionItem } from '../locataires/kit';
import type { InterventionActions } from './actions';
import type { DialogRequest } from './dialogs/DialogHost';
import type { InterventionDetail } from './model';

export function interventionMenu(intervention: InterventionDetail, actions: InterventionActions, show: (request: DialogRequest) => void): ActionItem[] {
  return [
    ...(actions.qualify ? [{ id: 'qualify', label: 'Qualifier', onSelect: () => { show({ name: 'qualify' }); } }] : []),
    ...(actions.assign ? [{ id: 'assign', label: intervention.supplier ? 'Changer de prestataire' : 'Assigner un prestataire', onSelect: () => { show({ name: 'assign' }); } }] : []),
    ...(actions.engage ? [{ id: 'engage', label: 'Engager les travaux', onSelect: () => { show({ name: 'engage' }); } }] : []),
    ...(actions.complete ? [{ id: 'complete', label: 'Marquer terminée', onSelect: () => { show({ name: 'complete' }); } }] : []),
    ...(actions.close ? [{ id: 'close', label: 'Clôturer', onSelect: () => { show({ name: 'close' }); } }] : []),
    ...(actions.reopen ? [{ id: 'reopen', label: 'Rouvrir', onSelect: () => { show({ name: 'reopen' }); } }] : []),
    ...(actions.decline ? [{ id: 'decline', label: 'Classer sans suite', tone: 'danger' as const, separatorBefore: true, onSelect: () => { show({ name: 'decline' }); } }] : []),
    ...(actions.cancel ? [{ id: 'cancel', label: 'Annuler l’intervention', tone: 'danger' as const, onSelect: () => { show({ name: 'cancel' }); } }] : []),
  ];
}
