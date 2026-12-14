'use client';

import { useGestionNavigation } from '../../locataires/kit';
import { QuotesPage } from '../QuotesPage';
import { QuoteSubmissionPage } from './QuoteSubmissionPage';

export function QuotesRoute() {
  const quoteId = useGestionNavigation().search.get('devis');
  return quoteId === null ? <QuotesPage /> : <QuoteSubmissionPage quoteId={quoteId} />;
}
