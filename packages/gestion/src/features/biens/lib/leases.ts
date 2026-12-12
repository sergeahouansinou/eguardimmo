import { externalPaths } from '../paths';

export function leaseIdOf(href: string): string | null {
  const prefix = externalPaths.lease('');
  return href.startsWith(prefix) && href.length > prefix.length ? href.slice(prefix.length) : null;
}
