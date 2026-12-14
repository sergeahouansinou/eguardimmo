"use client";

import { ReviseRentDialog, bauxPaths, errorMessage, tenantRequestsPaths, useArchiveLease, useDeleteLease, useDuplicateLease, useLeases, useNotify, useRenewLease } from "@eguardimmo/gestion";
import { ConfirmDialog } from "@eguardimmo/ui";
import { Archive, ArchiveRestore, Banknote, CalendarClock, ClipboardCheck, Copy, FileText, LogOut, Pencil, RefreshCw, Trash2, TrendingUp } from "lucide-react";
import { useEffect, useState } from "react";
import type { RowMenuItem } from "@/components/ui/RowMenu";
import { useLocation, useRefreshLocation } from "../api/queries";
import type { LeaseRow } from "../api/schemas";

export type LeaseRef = Pick<LeaseRow, "id" | "reference" | "phase" | "currency" | "is_archived" | "tenants">;

export const acceptsEuroEntry = (lease: Pick<LeaseRef, "currency">): boolean => lease.currency === "EUR";

export const isRemovableDraft = (lease: Pick<LeaseRef, "phase" | "is_archived">): boolean => lease.phase === "draft" && !lease.is_archived;

export const paymentHref = (lease: Pick<LeaseRef, "tenants">): string => {
  const tenant = lease.tenants[0];
  return tenant === undefined ? "/finances/encaissements/nouveau" : `/finances/encaissements/nouveau?locataire=${encodeURIComponent(tenant.id)}`;
};

function ReviseRentLoader({ leaseId, onClose }: { leaseId: string; onClose: () => void }) {
  const leases = useLeases();
  const notify = useNotify();
  const lease = leases.data?.find((entry) => entry.id === leaseId) ?? null;
  const unavailable = leases.isError || (leases.data !== undefined && lease === null);

  useEffect(() => {
    if (!unavailable) return;
    notify({ tone: "danger", title: "Révision impossible", description: "Ce bail n’a pas pu être chargé." });
    onClose();
  }, [unavailable, notify, onClose]);

  return <ReviseRentDialog lease={lease} onClose={onClose} />;
}

export function useLeaseActions({ onDeleted }: { onDeleted?: (ids: readonly string[]) => void } = {}) {
  const notify = useNotify();
  const { canWrite, canRecordPayment } = useLocation();
  const refresh = useRefreshLocation();
  const duplicate = useDuplicateLease();
  const remove = useDeleteLease();
  const archive = useArchiveLease();
  const renew = useRenewLease();
  const [revising, setRevising] = useState<string | null>(null);
  const [pendingDelete, setPendingDelete] = useState<readonly LeaseRef[]>([]);
  const [pendingArchive, setPendingArchive] = useState<LeaseRef | null>(null);
  const [pendingRenew, setPendingRenew] = useState<LeaseRef | null>(null);

  const attempt = async (failure: string, run: () => Promise<void>) => {
    try {
      await run();
    } catch (error) {
      notify({ tone: "danger", title: failure, description: errorMessage(error) });
    } finally {
      await refresh();
    }
  };

  const setArchived = (lease: LeaseRef, archived: boolean) =>
    attempt(archived ? "Archivage impossible" : "Désarchivage impossible", async () => {
      await archive.mutateAsync({ id: lease.id, archived });
      notify(archived ? { title: "Bail archivé", description: `${lease.reference} reste consultable dans l’onglet Archivés.` } : { title: "Bail désarchivé", description: lease.reference });
    });

  const confirmDelete = () => {
    const targets = pendingDelete;
    setPendingDelete([]);
    return attempt("Suppression impossible", async () => {
      for (const lease of targets) await remove.mutateAsync(lease.id);
      notify({ title: targets.length > 1 ? "Brouillons supprimés" : "Brouillon supprimé", description: targets.map((lease) => lease.reference).join(", ") });
      onDeleted?.(targets.map((lease) => lease.id));
    });
  };

  const confirmRenew = () => {
    const target = pendingRenew;
    setPendingRenew(null);
    if (target === null) return Promise.resolve();
    return attempt("Renouvellement impossible", async () => {
      const renewed = await renew.mutateAsync(target.id);
      notify({ title: "Bail renouvelé", description: `${target.reference} court maintenant jusqu’au ${renewed.end.split("-").reverse().join("/")}.` });
    });
  };

  const itemsFor = (lease: LeaseRef, { withOpen = true }: { withOpen?: boolean } = {}): RowMenuItem[] => {
    const euro = acceptsEuroEntry(lease);
    const items: (RowMenuItem & { hidden?: boolean })[] = [
      { id: "open", label: "Ouvrir le bail", icon: FileText, href: bauxPaths.detail(lease.id), hidden: !withOpen },
      { id: "edit", label: lease.phase === "draft" ? "Poursuivre la saisie" : "Modifier", icon: Pencil, href: bauxPaths.edit(lease.id), hidden: !canWrite || lease.phase === "ended" || !euro },
      { id: "payment", label: "Enregistrer un paiement", icon: Banknote, href: paymentHref(lease), hidden: !canRecordPayment || lease.phase === "draft" || lease.phase === "upcoming" },
      { id: "schedule", label: "Échéancier", icon: CalendarClock, href: bauxPaths.schedule(lease.id), hidden: lease.phase === "draft" },
      { id: "revise", label: "Réviser le loyer", icon: TrendingUp, onSelect: () => { setRevising(lease.id); }, hidden: !canWrite || lease.phase === "ended" || lease.phase === "draft" || !euro },
      { id: "renew", label: "Renouveler", icon: RefreshCw, onSelect: () => { setPendingRenew(lease); }, hidden: !canWrite || lease.phase !== "running" },
      { id: "edl", label: "Nouvel état des lieux", icon: ClipboardCheck, href: tenantRequestsPaths.inspectionNew(lease.id), hidden: !canWrite || lease.phase === "draft" },
      {
        id: "duplicate",
        label: "Dupliquer en brouillon",
        icon: Copy,
        hidden: !canWrite,
        onSelect: () => {
          void attempt("Duplication impossible", async () => {
            const copy = await duplicate.mutateAsync(lease.id);
            notify({ title: "Brouillon créé", description: copy.reference });
          });
        },
      },
      { id: "exit", label: "Préavis et sortie", icon: LogOut, href: bauxPaths.exit(lease.id), separatorBefore: true, hidden: lease.phase === "draft" || lease.phase === "upcoming" },
      lease.is_archived
        ? { id: "archive", label: "Désarchiver", icon: ArchiveRestore, separatorBefore: true, hidden: !canWrite, onSelect: () => { void setArchived(lease, false); } }
        : { id: "archive", label: "Archiver", icon: Archive, separatorBefore: true, hidden: !canWrite || (lease.phase !== "ended" && lease.phase !== "draft"), onSelect: () => { setPendingArchive(lease); } },
      { id: "delete", label: "Supprimer le brouillon", icon: Trash2, tone: "danger", hidden: !canWrite || !isRemovableDraft(lease), onSelect: () => { setPendingDelete([lease]); } },
    ];
    return items.filter((item) => item.hidden !== true);
  };

  const dialogs = (
    <>
      <ConfirmDialog
        open={pendingDelete.length > 0}
        onOpenChange={(open) => { if (!open) setPendingDelete([]); }}
        title={pendingDelete.length > 1 ? "Supprimer ces brouillons ?" : "Supprimer ce brouillon ?"}
        description="Les brouillons supprimés ne peuvent pas être récupérés. Un bail émis ne se supprime pas, il se résilie."
        confirmLabel="Supprimer"
        tone="danger"
        onConfirm={() => { void confirmDelete(); }}
      />
      <ConfirmDialog
        open={pendingArchive !== null}
        onOpenChange={(open) => { if (!open) setPendingArchive(null); }}
        title="Archiver ce bail ?"
        description={pendingArchive ? `Le bail ${pendingArchive.reference} sort des onglets courants. Rien n’est supprimé : il reste consultable dans l’onglet Archivés et peut être désarchivé.` : ""}
        confirmLabel="Archiver"
        onConfirm={() => {
          const target = pendingArchive;
          setPendingArchive(null);
          if (target !== null) void setArchived(target, true);
        }}
      />
      <ConfirmDialog
        open={pendingRenew !== null}
        onOpenChange={(open) => { if (!open) setPendingRenew(null); }}
        title="Renouveler ce bail ?"
        description={pendingRenew ? `Le terme du bail ${pendingRenew.reference} sera prolongé d’une nouvelle période. Le serveur refuse le renouvellement si le terme n’est pas atteint pour un bail reconduit tacitement, ou si un préavis est enregistré.` : ""}
        confirmLabel="Renouveler"
        onConfirm={() => { void confirmRenew(); }}
      />
      {revising === null ? null : <ReviseRentLoader leaseId={revising} onClose={() => { setRevising(null); void refresh(); }} />}
    </>
  );

  return { itemsFor, dialogs, requestDelete: setPendingDelete };
}
