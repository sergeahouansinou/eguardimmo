import { Suspense } from "react";
import { AgencyChrome } from "@/espace/AgencyChrome";
import { EspaceShell } from "./EspaceShell";

export default function EspaceLayout({ children }: LayoutProps<"/">) {
  return (
    <Suspense>
      <AgencyChrome>
        <EspaceShell>{children}</EspaceShell>
      </AgencyChrome>
    </Suspense>
  );
}
