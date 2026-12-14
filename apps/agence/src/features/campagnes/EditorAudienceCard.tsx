"use client";

import { CampaignBuildingPicker, reachOf } from "@eguardimmo/messagerie";
import type { AudienceOption, BuildingScope, CampaignAudienceKind } from "@eguardimmo/messagerie";
import { Alert } from "@eguardimmo/ui";
import { SectionCard } from "@/components/ui/SectionCard";
import { RadioCards } from "@/features/kit/OptionCards";
import { plural } from "@/features/portefeuille/labels";

export const recipientWords = (audience: CampaignAudienceKind, total: number): string =>
  audience === "mandants" ? plural(total, "mandant", "mandants") : plural(total, "locataire", "locataires");

export interface EditorAudienceCardProps {
  options: readonly AudienceOption[];
  audience: CampaignAudienceKind;
  scope: BuildingScope;
  buildingIds: string[];
  disabled: boolean;
  error: string | undefined;
  onChange: (audience: CampaignAudienceKind, scope: BuildingScope) => void;
  onBuildingsChange: (ids: string[]) => void;
}

export function EditorAudienceCard({ options, audience, scope, buildingIds, disabled, error, onChange, onBuildingsChange }: EditorAudienceCardProps) {
  const tenants = options.find((option) => option.audience === "tenants");
  const selected = options.find((option) => option.audience === audience);
  const reach = selected ? reachOf(selected, scope === "some" ? buildingIds : []) : null;
  const chosen = tenants?.buildings.filter((building) => buildingIds.includes(building.id)) ?? [];
  const value = audience === "tenants" && scope === "some" ? "tenants-some" : audience;

  const cards = options.flatMap((option) => {
    const whole = {
      value: option.audience,
      label: option.label,
      description: option.detail,
      trailing: String(option.count),
      disabled,
    };
    if (option.audience !== "tenants" || option.buildings.length === 0) return [whole];
    return [
      whole,
      {
        value: "tenants-some",
        label: "Un ou plusieurs immeubles",
        description: chosen.length > 0 ? chosen.map((building) => building.name).join(", ") : "Choisir les immeubles",
        ...(value === "tenants-some" && chosen.length > 0 && reach ? { trailing: String(reach.count) } : {}),
        disabled,
      },
    ];
  });

  const reachable = reach ? reach.count - reach.withoutEmail : 0;
  const noun = audience === "mandants" ? "mandants" : "locataires";

  return (
    <SectionCard title="Destinataires">
      <RadioCards
        legend="Destinataires"
        hideLegend
        options={cards}
        value={value}
        onValueChange={(next) => {
          if (next === "tenants-some") onChange("tenants", "some");
          else onChange(next === "mandants" ? "mandants" : "tenants", "all");
        }}
      />
      {tenants && value === "tenants-some" ? (
        <CampaignBuildingPicker buildings={tenants.buildings} selectedIds={buildingIds} noun="locataires" onChange={onBuildingsChange} error={error} />
      ) : null}
      {reach && reach.count > 0 ? (
        <Alert tone={reach.withoutEmail > 0 ? "warning" : "info"} title={`${reach.exact ? "" : "Jusqu’à "}${String(reachable)} ${noun} sur ${String(reach.count)} ont une adresse e-mail`}>
          {reach.withoutEmail > 0
            ? "Les fiches sans adresse ne recevront pas ce message : elles sont comptées comme ignorées à l’envoi."
            : `Chaque ${audience === "mandants" ? "mandant" : "locataire"} reçoit le message à part.`}
        </Alert>
      ) : null}
    </SectionCard>
  );
}
