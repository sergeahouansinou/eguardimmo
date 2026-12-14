"use client";

import { DocumentsLibraryAddPage, DocumentsLibraryPage } from "@eguardimmo/gestion";
import { useMemo } from "react";
import { bindLot } from "@/features/gestion/bind";
import { usePortefeuille } from "@/features/portefeuille/queries";

function useSubjectOptions() {
  const portefeuille = usePortefeuille().data;
  return useMemo(() => {
    const mandats = portefeuille?.data.mandats ?? [];
    return {
      mandates: mandats
        .filter((mandat) => mandat.archived !== true)
        .map((mandat) => ({ value: mandat.id, label: [mandat.number, portefeuille?.mandant(mandat.mandantId)?.name].filter(Boolean).join(" · ") })),
      mandants: (portefeuille?.data.mandants ?? []).map((mandant) => ({ value: mandant.id, label: mandant.name })),
    };
  }, [portefeuille]);
}

export const DocumentsLibraryScreen = bindLot(DocumentsLibraryPage);

export const DocumentsLibraryAddScreen = bindLot(function DocumentsLibraryAddScreen() {
  const { mandates, mandants } = useSubjectOptions();
  return <DocumentsLibraryAddPage mandateOptions={mandates} mandantOptions={mandants} />;
});
