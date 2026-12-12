export function requiredFieldsLabel(filled: number, total: number): string {
  return `${String(filled)} ${filled > 1 ? 'champs obligatoires' : 'champ obligatoire'} sur ${String(total)} ${total > 1 ? 'remplis' : 'rempli'}`;
}

export function RequiredFieldsCount({ fields }: { fields: readonly boolean[] }) {
  return <p className="text-caption text-fg-subtle">{requiredFieldsLabel(fields.filter(Boolean).length, fields.length)}</p>;
}
