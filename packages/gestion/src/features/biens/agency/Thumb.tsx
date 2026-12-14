'use client';

import { Icon, cx } from '@eguardimmo/ui';
import { Image as ImageIcon } from 'lucide-react';

export function Thumb({ url, alt = '', className }: { url: string | null; alt?: string; className?: string }) {
  if (url) return <img src={url} alt={alt} crossOrigin="use-credentials" loading="lazy" className={cx('block bg-muted object-cover', className)} />;
  return (
    <span aria-hidden="true" className={cx('flex items-center justify-center bg-muted text-fg-subtle', className)}>
      <Icon icon={ImageIcon} size={20} />
    </span>
  );
}
