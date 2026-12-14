'use client';

import { Crown, Sparkles } from 'lucide-react';
import { Icon, cx } from '@eguardimmo/ui';
import type { LinkComponent } from '@eguardimmo/ui';
import type { ShellSubscription } from '../data/schemas';

const shortDate = new Intl.DateTimeFormat('fr-FR', { day: 'numeric', month: 'short', timeZone: 'Europe/Paris' });

function statusNote(subscription: ShellSubscription): string | null {
  switch (subscription.status) {
    case 'trialing':
      return subscription.trialEndsAt === null ? 'essai' : `essai jusqu’au ${shortDate.format(new Date(subscription.trialEndsAt))}`;
    case 'past_due':
      return 'paiement en attente';
    case 'cancelling':
      return 'résiliation prévue';
    case 'ended':
      return 'terminée';
    case 'free':
    case 'active':
      return null;
  }
}

function toneOf(subscription: ShellSubscription): string {
  if (subscription.status === 'past_due' || subscription.status === 'ended') return 'bg-danger text-danger-fg';
  if (subscription.code === 'free') return 'bg-action-subtle text-action-on-subtle';
  return 'bg-nav text-nav-active';
}

function workbenchTone(subscription: ShellSubscription): { badge: string; change: string } {
  if (subscription.status === 'past_due' || subscription.status === 'ended') return { badge: 'border-danger-line bg-danger text-danger-fg', change: 'bg-surface text-danger-fg' };
  if (subscription.code === 'free') return { badge: 'border-line bg-surface text-fg', change: 'bg-action text-on-action' };
  return { badge: 'border-nav bg-nav text-nav-active', change: 'bg-nav-fg/15 text-nav-fg' };
}

export interface PlanBadgeProps {
  subscription: ShellSubscription;
  href: string;
  Link: LinkComponent;
  appearance?: 'default' | 'workbench';
}

export function PlanBadge({ subscription, href, Link, appearance = 'default' }: PlanBadgeProps) {
  const note = statusNote(subscription);
  const workbench = appearance === 'workbench' ? workbenchTone(subscription) : null;
  return (
    <Link
      href={href}
      aria-label={`Formule ${subscription.name}${note ? ` · ${note}` : ''}, changer de formule`}
      className={cx(
        'inline-flex shrink-0 items-center gap-1.5 rounded-full text-[13px] leading-5 font-semibold whitespace-nowrap hover:opacity-90 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-focus',
        workbench ? cx('h-[34px] border pr-1 pl-2.5', workbench.badge) : cx('h-8 px-3', toneOf(subscription)),
      )}
    >
      <Icon icon={subscription.code === 'free' ? Sparkles : Crown} size={14} />
      <span>{subscription.name}</span>
      {note ? <span className="font-normal">{`· ${note}`}</span> : null}
      {workbench ? (
        <span className={cx('hidden h-[26px] items-center rounded-full px-2.5 text-caption font-semibold lg:inline-flex', workbench.change)}>Changer</span>
      ) : (
        <span className="hidden font-normal underline underline-offset-2 xl:inline">Changer</span>
      )}
    </Link>
  );
}
