abstract final class CampaignRules() {
  static const maxSubjectLength = 140;
  static const maxBodyLength = 10000;
  static const maxAttachments = 3;
  static const maxAttachmentBytes = 5 * 1024 * 1024;
  static const scheduleLead = Duration(minutes: 15);

  static const scheduleTooSoon =
      'Choisissez une date et une heure au moins 15 minutes dans le futur.';

  /// Contrôle de confort : le serveur reste seul juge de la date.
  static String? checkSchedule(DateTime when, DateTime now) =>
      when.isBefore(now.add(scheduleLead)) ? scheduleTooSoon : null;

  static DateTime suggestedSchedule(DateTime now) =>
      DateTime(now.year, now.month, now.day + 1, 9);
}
