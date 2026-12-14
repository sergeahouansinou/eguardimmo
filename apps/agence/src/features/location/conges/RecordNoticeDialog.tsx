"use client";

import { NoticeDialog, useLeases, useTenants, tenantNameOf } from "@eguardimmo/gestion";
import { Alert, Button, Dialog, DialogClose, DialogContent, Select } from "@eguardimmo/ui";
import { useState } from "react";

export function RecordNoticeDialog({ onClose }: { onClose: () => void }) {
  const leases = useLeases();
  const tenants = useTenants();
  const [leaseId, setLeaseId] = useState("");
  const [confirmed, setConfirmed] = useState(false);
  const running = (leases.data ?? []).filter((lease) => lease.status === "en_cours" && lease.unsupported === undefined && !lease.archived);
  const lease = running.find((entry) => entry.id === leaseId);
  const namesOf = (ids: readonly string[]) =>
    ids
      .map((id) => tenants.data?.find((tenant) => tenant.id === id))
      .flatMap((tenant) => (tenant ? [tenantNameOf(tenant)] : []))
      .join(", ");

  if (confirmed && lease) return <NoticeDialog lease={lease} exit={undefined} open onOpenChange={(open) => { if (!open) onClose(); }} />;

  return (
    <Dialog open onOpenChange={(open) => { if (!open) onClose(); }}>
      <DialogContent title="Enregistrer un congé" description="Choisissez le bail concerné, puis renseignez la réception et le départ.">
        <div className="flex flex-col gap-3 p-4">
          {leases.isError ? <Alert tone="danger" title="Les baux n’ont pas pu être chargés">Fermez puis réessayez.</Alert> : null}
          <Select
            label="Bail *"
            placeholder="Choisir un bail en cours"
            searchable
            searchPlaceholder="Rechercher un bail ou un locataire"
            emptyLabel="Aucun bail en cours"
            value={leaseId}
            onValueChange={setLeaseId}
            options={running.map((entry) => ({ value: entry.id, label: [entry.reference, namesOf(entry.tenantIds)].filter(Boolean).join(" · ") }))}
          />
          <div className="flex flex-wrap justify-end gap-2">
            <DialogClose asChild>
              <Button variant="ghost">Annuler</Button>
            </DialogClose>
            <Button disabled={lease === undefined} onClick={() => { setConfirmed(true); }}>Continuer</Button>
          </div>
        </div>
      </DialogContent>
    </Dialog>
  );
}
