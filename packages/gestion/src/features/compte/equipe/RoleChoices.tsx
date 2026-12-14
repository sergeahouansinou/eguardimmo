'use client';

import { Card, CardTitle, cx } from '@eguardimmo/ui';
import { INVITABLE_ROLES, ROLE_LABELS, ROLE_SUMMARIES } from './schemas';
import type { InvitableRole } from './schemas';

export interface RoleChoicesProps {
  value: InvitableRole;
  onChange: (role: InvitableRole) => void;
  roles?: readonly InvitableRole[];
}

export function RoleChoices({ value, onChange, roles = INVITABLE_ROLES }: RoleChoicesProps) {
  return (
    <Card role="group" aria-labelledby="ei-r" className="px-4 py-3">
      <CardTitle as="h2" id="ei-r">
        Rôle *
      </CardTitle>
      <div role="radiogroup" aria-labelledby="ei-r" className="flex flex-col gap-2">
        {roles.map((role) => {
          const checked = role === value;
          return (
            <div
              key={role}
              className={cx(
                'relative flex items-center gap-2.5 rounded-lg border px-3 py-2.5 has-[:focus-visible]:outline-2 has-[:focus-visible]:outline-offset-2 has-[:focus-visible]:outline-focus',
                checked ? 'border-2 border-action bg-action-subtle px-[11px] py-[9px]' : 'border-line',
              )}
            >
              <input id={`ei-role-${role}`} type="radio" name="role" value={role} checked={checked} onChange={() => { onChange(role); }} className="size-4 accent-action" />
              <label htmlFor={`ei-role-${role}`} className="flex min-w-0 cursor-pointer flex-col after:absolute after:inset-0">
                <b className="text-body font-medium text-fg">{ROLE_LABELS[role]}</b>
                <span className="text-caption text-fg-subtle">{ROLE_SUMMARIES[role]}</span>
              </label>
            </div>
          );
        })}
      </div>
    </Card>
  );
}
