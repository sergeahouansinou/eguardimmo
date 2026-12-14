import type { Metadata } from "next";
import { Suspense } from "react";
import { MandantFormApiPage } from "@/features/portefeuille/mandants/MandantFormApiPage";
import { MandantFormPage } from "@/features/portefeuille/mandants/MandantFormPage";
import { PageSkeleton } from "@/components/ui/PageSkeleton";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Nouveau mandant" };

export default function Page() {
  return (
    <Suspense fallback={<PageSkeleton />}>
      {dataSource === "api" ? <MandantFormApiPage /> : <MandantFormPage />}
    </Suspense>
  );
}
