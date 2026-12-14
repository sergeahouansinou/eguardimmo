import type { Metadata } from "next";
import { ProfileApiPage } from "@/features/compte/api/ProfileApiPage";
import { ProfilePage } from "@/features/compte/ProfilePage";
import { dataSource } from "@/lib/env";

export const metadata: Metadata = { title: "Mon compte" };

export default function Page() {
  return dataSource === "api" ? <ProfileApiPage /> : <ProfilePage />;
}
