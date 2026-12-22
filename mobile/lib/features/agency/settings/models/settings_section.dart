enum SettingsSection(final String wire) {
  general('general'),
  billing('billing'),
  charges('charges'),
  deposit('deposit'),
  irl('irl'),
  notifications('notifications');

  static SettingsSection parse(String wire) {
    for (final section in values) {
      if (section.wire == wire) return section;
    }
    throw FormatException('« section » : valeur inconnue « $wire »');
  }
}
