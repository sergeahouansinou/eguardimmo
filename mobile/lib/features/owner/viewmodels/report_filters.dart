enum ReportStatusFilter(final String label) {
  all('Tous'),
  fresh('Nouveaux'),
  consulted('Consultés'),
  superseded('Remplacés'),
}

enum ReportReadFilter(final String label) {
  all('Tous'),
  unread('Non lus'),
  read('Lus'),
}

enum ReportWorksFilter(final String label) {
  all('Tous'),
  withWorks('Avec travaux'),
  withoutWorks('Sans travaux'),
}
