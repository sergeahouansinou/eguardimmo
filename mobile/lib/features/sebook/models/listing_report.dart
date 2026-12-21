enum ReportTarget(final String wire, final String label) {
  listing('listing', 'Cette annonce'),
  agency('agency', 'Cette agence'),
}

enum ReportReason(final String wire, final String label) {
  scam('scam', 'Arnaque ou escroquerie'),
  offTopic('duplicate_or_off_topic', 'Annonce répétée ou hors sujet'),
  misleading('misleading', 'Informations mensongères'),
  offensive('offensive_or_illegal', 'Contenu offensant ou illicite'),
  alreadyPublished('already_published', 'Déjà publié ailleurs'),
  other('other', 'Autre raison'),
}
