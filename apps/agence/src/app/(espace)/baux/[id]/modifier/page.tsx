import type { Metadata } from "next";
import { BailFormApiScreen, BailFormScreen } from "@/features/gestion/screens";
import { WithId } from "@/features/gestion/WithId";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Modifier le bail" };

export default function Page({ params }: PageProps<"/baux/[id]/modifier">) {
  const Screen = dataSource === "api" ? BailFormApiScreen : BailFormScreen;
  return <WithId params={params}>{(id) => <Screen id={id} />}</WithId>;
}
