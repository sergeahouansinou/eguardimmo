"use client";

import { tenantNameOf, tenantRequestsPaths, useLeases, useTenants } from "@eguardimmo/gestion";
import { Alert, Button, Dialog, DialogClose, DialogContent, Select } from "@eguardimmo/ui";
import { useRouter } from "next/navigation";
import { useState } from "react";

export function ChooseLeaseDialog({ onClose }: { onClose: () => void }) {
  const router = useRouter();
  const leases = useLeases();
  const tenants = useTenants();
  const [leaseId, setLeaseId] = useState("");
  const eligible = (leases.data ?? []).filter((lease) => lease.status !== "brouillon" && !lease.archived);
  const namesOf = (ids: readonly string[]) =>
    ids
      .map((id) => tenants.data?.find((tenant) => tenant.id === id))
      .flatMap((tenant) => (tenant ? [tenantNameOf(tenant)] : []))
      .join(", ");

  return (
    <Dialog open onOpenChange={(open) => { if (!open) onClose(); }}>
      <DialogContent title="Nouvel état des lieux" description="Choisissez le bail concerné.">
        <div className="flex flex-col gap-3 p-4">
          {leases.isError ? <Alert tone="danger" title="Les baux n’ont pas pu être chargés">Fermez puis réessayez.</Alert> : null}
          <Select
            label="Bail *"
            placeholder="Choisir un bail"
            searchable
            searchPlaceholder="Rechercher un bail ou un locataire"
            emptyLabel="Aucun bail"
            value={leaseId}
            onValueChange={setLeaseId}
            options={eligible.map((lease) => ({ value: lease.id, label: [lease.reference, namesOf(lease.tenantIds)].filter(Boolean).join(" · ") }))}
          />
          <div className="flex flex-wrap justify-end gap-2">
            <DialogClose asChild>
              <Button variant="ghost">Annuler</Button>
            </DialogClose>
            <Button disabled={leaseId === ""} onClick={() => { router.push(tenantRequestsPaths.inspectionNew(leaseId)); }}>Continuer</Button>
          </div>
        </div>
      </DialogContent>
    </Dialog>
  );
}
