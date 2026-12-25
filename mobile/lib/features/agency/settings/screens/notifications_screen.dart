import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/brightness.dart';
import '../../../../core/theme/tokens.dart';
import '../../org_ui/ag_fields.dart';
import '../../org_ui/ag_icon_chip.dart';
import '../../org_ui/ag_overlays.dart';
import '../models/notification_settings.dart';
import '../models/settings_data.dart';
import '../viewmodels/settings_viewmodel.dart';
import '../widgets/settings_card.dart';
import '../widgets/settings_form_page.dart';
import '../widgets/settings_format.dart';
import '../widgets/settings_icons.dart';
import '../widgets/settings_loader.dart';
import '../widgets/settings_save.dart';

/// Planche 179 : délais, canaux et événements des notifications de l'équipe.
class const NotificationsScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SettingsLoader(
    title: 'Notifications',
    builder: (_, data) => _NotificationsForm(data: data),
  );
}

class const _NotificationsForm({required final SettingsData data})
    extends StatefulWidget {
  static const requiredMessage = 'Champ requis';

  @override
  State<_NotificationsForm> createState() => _NotificationsFormState();
}

class _NotificationsFormState() extends State<_NotificationsForm> {
  late final TextEditingController _due;
  late final TextEditingController _late;
  late Map<NotificationChannel, bool> _channels;
  late Map<NotificationEvent, bool> _events;
  bool _tried = false;
  String? _failure;

  static const _channelIcons = {
    NotificationChannel.email: SettingsIcons.email,
    NotificationChannel.push: SettingsIcons.notifications,
    NotificationChannel.inApp: SettingsIcons.inApp,
  };

  @override
  void initState() {
    super.initState();
    final settings = widget.data.bundle.notifications;
    _due = TextEditingController(text: '${settings.dueDaysBefore}');
    _late = TextEditingController(text: '${settings.lateDaysAfter}');
    _channels = {...settings.channels};
    _events = {...settings.events};
  }

  @override
  void dispose() {
    _due.dispose();
    _late.dispose();
    super.dispose();
  }

  static int? _days(String text) => RegExp(r'^\d{1,2}$').hasMatch(text.trim())
      ? int.parse(text.trim())
      : null;

  Future<void> _save() async {
    setState(() {
      _tried = true;
      _failure = null;
    });
    final due = _days(_due.text);
    final late = _days(_late.text);
    if (due == null || late == null) return;
    final settings = NotificationSettings(
      dueDaysBefore: due,
      lateDaysAfter: late,
      channels: _channels,
      events: _events,
    );
    final viewModel = context.read<SettingsViewModel>();
    final failure = await saveSettings(
      context,
      () => viewModel.saveNotifications(settings),
    );
    if (!mounted) return;
    setState(() => _failure = failure);
    if (failure == null) {
      agToast(context, 'Paramètres notifications sauvegardés');
    }
  }

  Widget _delay(String label, String placeholder, TextEditingController c) {
    final error = _tried && _days(c.text) == null
        ? _NotificationsForm.requiredMessage
        : null;
    return AgFieldRow(
      label: label,
      required: true,
      error: error,
      child: AgTextInput(
        controller: c,
        placeholder: placeholder,
        semanticLabel: label,
        invalid: error != null,
        keyboardType: TextInputType.number,
        formatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(2),
        ],
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final errors = _tried
        ? [_due, _late].where((c) => _days(c.text) == null).length
        : 0;
    return SettingsFormPage(
      title: 'Notifications',
      canEdit: widget.data.canEdit,
      busy: context.watch<SettingsViewModel>().busy,
      onSave: _save,
      failure: _failure,
      summary: errors == 0 ? null : SettingsFormat.corrections(errors),
      children: [
        SettingsCard(
          title: 'Délais de notification',
          children: [
            AgFieldSet(
              children: [
                _delay('Jours avant échéance loyer', '3', _due),
                _delay('Jours après impayé', '5', _late),
              ],
            ),
          ],
        ),
        SettingsCard(
          title: 'Canaux de notification',
          gap: 0,
          children: [
            for (final channel in NotificationChannel.values)
              _SwitchLine(
                icon: AgIconChip(icon: _channelIcons[channel]!),
                label: channel.label,
                description: channel.description,
                value: _channels[channel] ?? false,
                onChanged: (value) =>
                    setState(() => _channels = {..._channels, channel: value}),
              ),
          ],
        ),
        SettingsCard(
          title: 'Événements suivis par l’équipe',
          gap: 0,
          ruled: false,
          children: [
            for (final event in NotificationEvent.values)
              _SwitchLine(
                label: event.label,
                description: event.description,
                value: _events[event] ?? false,
                onChanged: (value) =>
                    setState(() => _events = {..._events, event: value}),
              ),
          ],
        ),
      ],
    );
  }
}

class const _SwitchLine({
  required final String label,
  required final String description,
  required final bool value,
  required final ValueChanged<bool> onChanged,
  final Widget? icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          spacing: 10,
          children: [
            ?icon,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 13,
                      height: 18 / 13,
                      fontWeight: FontWeight.w600,
                      color: EgBrightness.pick(
                        const Color(0xFF14202A),
                        EgTokens.darkTextDefault,
                      ),
                    ),
                  ),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 12,
                      height: 16 / 12,
                      color: EgBrightness.pick(
                        const Color(0xFF5F7176),
                        EgTokens.darkTextSubtle,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            AgSwitch(value: value, onChanged: onChanged, semanticLabel: label),
          ],
        ),
      ),
    );
  }
}
