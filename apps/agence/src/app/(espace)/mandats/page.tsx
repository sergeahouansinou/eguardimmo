import type { Metadata } from "next";
import { Suspense } from "react";
import { MandatsApiPage } from "@/features/portefeuille/mandats/MandatsApiPage";
import { MandatsPage } from "@/features/portefeuille/mandats/MandatsPage";
import { PageSkeleton } from "@/components/ui/PageSkeleton";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Mandats" };

export default function Page() {
  return (
    <Suspense fallback={<PageSkeleton />}>
      {dataSource === "api" ? <MandatsApiPage /> : <MandatsPage />}
    </Suspense>
  );
}
