"use client";

import { Badge, Button } from "@eguardimmo/ui";
import { CircleAlert } from "lucide-react";
import Link from "next/link";
import { useState } from "react";
import { ListRow } from "@/components/ui/ListRow";
import { SectionCard } from "@/components/ui/SectionCard";
import type { NextAction } from "./detailView";

const PREVIEW = 3;

export function NextActionsCard({ actions }: { actions: readonly NextAction[] }) {
  const [expanded, setExpanded] = useState(false);
  const shown = expanded ? actions : actions.slice(0, PREVIEW);

  return (
    <SectionCard
      title="Prochaines actions"
      action={actions.length > PREVIEW ? <Button variant="ghost" size="sm" onClick={() => { setExpanded((value) => !value); }}>{expanded ? "Voir moins" : `Tout voir, ${String(actions.length)}`}</Button> : undefined}
    >
      {actions.length === 0 ? <p className="text-body text-fg-subtle">Aucune action en attente.</p> : null}
      <div>
        {shown.map((action) => (
          <ListRow
            key={action.id}
            icon={CircleAlert}
            tone="warning"
            title={<Link href={action.href} className="hover:underline">{action.title}</Link>}
            caption={action.detail}
            trailing={action.badge === null ? null : <Badge tone="neutral">{action.badge}</Badge>}
          />
        ))}
      </div>
    </SectionCard>
  );
}
