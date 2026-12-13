import { ExternalLink } from 'lucide-react';
import { Alert, Button, Icon } from '@eguardimmo/ui';
import { authUrl } from '../lib/spaceUrls';

export const TWO_FACTOR_SETUP_PATH = '/compte/securite/double-authentification';

export function TwoFactorRequired() {
  return (
    <Alert tone="warning" title="Activez la double authentification">
      <span className="flex flex-col items-start gap-2">
        Votre organisation l’exige pour accéder à ses données. Une fois activée, revenez sur cet onglet : l’espace se recharge seul.
        <Button variant="primary" size="sm" asChild>
          <a href={authUrl(TWO_FACTOR_SETUP_PATH)} target="_blank" rel="noopener noreferrer">
            Activer la double authentification
            <Icon icon={ExternalLink} />
            <span className="sr-only">, s’ouvre dans un nouvel onglet</span>
          </a>
        </Button>
      </span>
    </Alert>
  );
}
