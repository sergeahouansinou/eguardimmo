import type { Metadata } from "next";
import { Suspense } from "react";
import { MandantsApiPage } from "@/features/portefeuille/mandants/MandantsApiPage";
import { MandantsPage } from "@/features/portefeuille/mandants/MandantsPage";
import { PageSkeleton } from "@/components/ui/PageSkeleton";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Mandants" };

export default function Page() {
  return (
    <Suspense fallback={<PageSkeleton />}>
      {dataSource === "api" ? <MandantsApiPage /> : <MandantsPage />}
    </Suspense>
  );
}
