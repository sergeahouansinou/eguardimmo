import { ExternalLink } from 'lucide-react';
import { Alert, Button, Icon } from '@eguardimmo/ui';
import { useTwoFactorEnabled } from '../data/queries';
import { authUrl } from '../lib/spaceUrls';
import { useRecentMark } from '../lib/storedValue';
import { TWO_FACTOR_SETUP_PATH } from './TwoFactorRequired';

export const TWO_FACTOR_LATER_KEY = 'eg-2fa-plus-tard';
export const TWO_FACTOR_LATER_DAYS = 30;
const DAY_MS = 86_400_000;

export function TwoFactorReminder() {
  const enabled = useTwoFactorEnabled();
  const [postponed, postpone] = useRecentMark(TWO_FACTOR_LATER_KEY, TWO_FACTOR_LATER_DAYS * DAY_MS);
  if (enabled !== false || postponed) return null;
  return (
    <Alert tone="info" title="Protégez votre compte">
      <span className="flex flex-col items-start gap-2">
        La double authentification ajoute un code à usage unique à votre mot de passe. Vous pouvez l’activer maintenant ou plus tard.
        <span className="flex flex-wrap items-center gap-2">
          <Button variant="primary" size="sm" asChild>
            <a
              href={authUrl(TWO_FACTOR_SETUP_PATH)}
              target="_blank"
              rel="noopener noreferrer"
              aria-label="Activer la double authentification, s’ouvre dans un nouvel onglet"
            >
              Activer
              <Icon icon={ExternalLink} />
            </a>
          </Button>
          <Button variant="ghost" size="sm" onClick={postpone}>
            Plus tard
          </Button>
        </span>
      </span>
    </Alert>
  );
}
