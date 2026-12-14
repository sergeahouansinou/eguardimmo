"use client";

import { Avatar, Button, Icon } from "@eguardimmo/ui";
import { Building2 } from "lucide-react";
import Link from "next/link";
import type { ReactNode } from "react";
import { SectionCard } from "@/components/ui/SectionCard";
import { unitDescription } from "@/features/portefeuille/api/reportingFormat";
import { mandantHref, mandatHref } from "@/espace/routes";
import { initialsOf } from "@/lib/text";
import { streetText } from "../../api/format";
import type { LeaseDetail } from "../../api/schemas";

function PartyRow({ media, title, caption, href, label }: { media: ReactNode; title: string; caption: ReactNode; href: string; label: string }) {
  return (
    <li className="flex items-center gap-3 border-b border-line py-2 last:border-b-0">
      {media}
      <span className="min-w-0 flex-1">
        <span className="block text-body-strong text-fg">{title}</span>
        <span className="block text-caption text-fg-subtle">{caption}</span>
      </span>
      <Button asChild variant="ghost" size="sm">
        <Link href={href} aria-label={label}>Ouvrir</Link>
      </Button>
    </li>
  );
}

export function PartiesCard({ lease }: { lease: LeaseDetail }) {
  const { unit, mandant, mandate } = lease;

  return (
    <SectionCard title="Parties au bail">
      <ul>
        {lease.tenants.map((tenant) => (
          <PartyRow
            key={tenant.id}
            media={<Avatar initials={initialsOf(tenant.display_name)} size="md" />}
            title={tenant.display_name}
            caption={tenant.portal_active ? "Locataire · espace locataire actif" : "Locataire · espace locataire non activé"}
            href={`/locataires/${tenant.id}`}
            label={`Ouvrir la fiche de ${tenant.display_name}`}
          />
        ))}
        {unit === null ? null : (
          <PartyRow
            media={<span aria-hidden="true" className="flex size-8 shrink-0 items-center justify-center rounded-md bg-muted text-fg-subtle"><Icon icon={Building2} /></span>}
            title={`${unit.reference}, ${streetText(unit)}`}
            caption={`${unitDescription(unit)}${unit.floor === null ? "" : ` · ${unit.floor === 0 ? "rez-de-chaussée" : `${String(unit.floor)}${unit.floor === 1 ? "er" : "e"} étage`}`}`}
            href={`/biens/${unit.id}`}
            label={`Ouvrir le bien ${unit.reference}`}
          />
        )}
        {mandant === null ? null : (
          <PartyRow
            media={<Avatar initials={initialsOf(mandant.display_name)} size="md" />}
            title={mandant.display_name}
            caption={
              mandate === null ? (
                "Mandant"
              ) : (
                <>
                  Mandant · <Link href={mandatHref(mandate.id)} className="hover:underline">{`mandat ${mandate.reference}`}</Link>
                </>
              )
            }
            href={mandantHref(mandant.id)}
            label={`Ouvrir la fiche de ${mandant.display_name}`}
          />
        )}
      </ul>
    </SectionCard>
  );
}
