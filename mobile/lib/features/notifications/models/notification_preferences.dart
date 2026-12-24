import '../../../core/utils/json_reader.dart';

enum NotificationChannel(final String wire, final String label) {
  inApp('in_app', 'Application'),
  email('email', 'E-mail'),
  push('push', 'Mobile');

  static NotificationChannel? parse(String wire) {
    for (final channel in values) {
      if (channel.wire == wire) return channel;
    }
    return null;
  }
}

class const ChannelSetting({
  required final NotificationChannel channel,
  required final bool enabled,
  required final bool locked,
}) {
  ChannelSetting withEnabled(bool value) =>
      ChannelSetting(channel: channel, enabled: value, locked: locked);
}

class const TypePreference({
  required final String type,
  required final String label,
  required final String group,
  required final List<ChannelSetting> channels,
}) {
  factory TypePreference.fromJson(Map<String, Object?> json) => TypePreference(
    type: Json.string(json, 'type'),
    label: Json.string(json, 'label'),
    group: Json.string(json, 'group'),
    channels: [
      for (final entry in Json.list(json['channels'], 'channels'))
        ?_channel(Json.object(entry, 'canal')),
    ],
  );

  static ChannelSetting? _channel(Map<String, Object?> json) {
    final channel = NotificationChannel.parse(Json.string(json, 'channel'));
    if (channel == null) return null;
    return ChannelSetting(
      channel: channel,
      enabled: Json.boolean(json, 'enabled'),
      locked: Json.boolean(json, 'locked'),
    );
  }

  ChannelSetting? setting(NotificationChannel channel) {
    for (final candidate in channels) {
      if (candidate.channel == channel) return candidate;
    }
    return null;
  }

  TypePreference withChannel(NotificationChannel channel, bool enabled) =>
      TypePreference(
        type: type,
        label: label,
        group: group,
        channels: [
          for (final candidate in channels)
            candidate.channel == channel
                ? candidate.withEnabled(enabled)
                : candidate,
        ],
      );
}

class const PreferenceChange({
  required final String type,
  required final NotificationChannel channel,
  required final bool enabled,
}) {}

/// Les types d'alerte d'un même groupe (« Finances », « Baux »…) : une
/// ligne de l'écran, dont chaque canal s'applique à tous ses types.
class const PreferenceGroup({
  required final String label,
  required final List<TypePreference> types,
}) {
  String get summary => [for (final type in types) type.label].join(' · ');

  Iterable<ChannelSetting> settings(NotificationChannel channel) sync* {
    for (final type in types) {
      final setting = type.setting(channel);
      if (setting != null) yield setting;
    }
  }
}

class const NotificationPreferences(final List<TypePreference> types) {
  factory NotificationPreferences.fromJson(Map<String, Object?> json) =>
      NotificationPreferences([
        for (final entry in Json.list(json['types'], 'types'))
          TypePreference.fromJson(Json.object(entry, 'type')),
      ]);

  List<PreferenceGroup> get groups => [
    for (final MapEntry(:key, :value) in byGroup.entries)
      PreferenceGroup(label: key, types: value),
  ];

  Map<String, List<TypePreference>> get byGroup {
    final groups = <String, List<TypePreference>>{};
    for (final type in types) {
      groups.putIfAbsent(type.group, () => []).add(type);
    }
    return groups;
  }
}
