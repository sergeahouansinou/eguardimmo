import type { Tone } from '@eguardimmo/shell';
import { BellRing, Ban, CalendarClock, FileText, Gavel, Mail, MapPin, NotebookPen, Phone, Send } from 'lucide-react';
import type { LucideIcon } from 'lucide-react';
import type { ActType } from './model';

export const actStyle: Record<ActType, { icon: LucideIcon; tone: Tone }> = {
  reminder: { icon: BellRing, tone: 'neutral' },
  formal_notice: { icon: FileText, tone: 'warning' },
  call: { icon: Phone, tone: 'neutral' },
  email: { icon: Mail, tone: 'neutral' },
  visit: { icon: MapPin, tone: 'neutral' },
  payment_plan: { icon: CalendarClock, tone: 'info' },
  bailiff_action: { icon: Gavel, tone: 'warning' },
  note: { icon: NotebookPen, tone: 'neutral' },
  transmission: { icon: Send, tone: 'info' },
  revocation: { icon: Ban, tone: 'danger' },
};
