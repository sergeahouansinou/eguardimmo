import { plural } from "../labels";

export function requiredFieldsLabel(filled: number, total: number): string {
  return `${plural(filled, "champ obligatoire", "champs obligatoires")} sur ${String(total)} ${total > 1 ? "remplis" : "rempli"}`;
}

export function countFilled(fields: readonly boolean[]): { filled: number; total: number } {
  return { filled: fields.filter(Boolean).length, total: fields.length };
}

export function RequiredFieldsCount({ fields }: { fields: readonly boolean[] }) {
  const { filled, total } = countFilled(fields);
  return <p className="text-caption text-fg-subtle">{requiredFieldsLabel(filled, total)}</p>;
}
