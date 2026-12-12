import type { Metadata } from "next";
import { ApiOnly } from "@/features/gestion/ApiOnly";
import { GrandLivrePage } from "@/features/comptabilite/GrandLivrePage";

export const metadata: Metadata = { title: "Grand livre" };

export default function Page() {
  return (
    <ApiOnly>
      <GrandLivrePage />
    </ApiOnly>
  );
}
