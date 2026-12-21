import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/guarded_write.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/confirm_sheet.dart';
import '../../../core/widgets/field_sheet.dart';
import '../../../core/widgets/image_upload_zone.dart';
import '../../../core/widgets/inline_message.dart';
import '../../../core/widgets/nav_tile.dart';
import '../../../core/widgets/ruled.dart';
import '../../../core/widgets/status_pill.dart';
import '../../../core/widgets/sub_page_scaffold.dart';
import '../../auth/models/app_user.dart';
import '../../auth/viewmodels/session_viewmodel.dart';
import '../../auth/widgets/session_gate.dart';
import '../services/account_service.dart';
import '../widgets/user_avatar.dart';

class const ProfileScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return SubPageScaffold(
      title: 'Profil',
      fallbackRoute: RouteName.account,
      body: SessionGate(
        signedOutMessage: 'Connectez-vous pour modifier votre profil.',
        builder: (context, user) => _ProfileBody(user: user),
      ),
    );
  }
}

class const _ProfileBody({required final AppUser user}) extends StatefulWidget {
  @override
  State<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState() extends State<_ProfileBody> {
  String? _notice;
  String? _failure;
  bool _removing = false;

  AccountService get _service => context.read<AccountService>();

  void _announce(String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _editName() async {
    final session = context.read<SessionViewModel>();
    final saved = await showFieldSheet(
      context,
      title: 'Votre nom',
      fields: [
        SheetField(
          key: 'name',
          label: 'Nom complet',
          placeholder: 'Awa Koné',
          initial: widget.user.name,
          maxLength: 255,
          autofillHints: const [AutofillHints.name],
          validator: (value) => (value?.trim().length ?? 0) < 2
              ? 'Deux caractères au minimum.'
              : null,
        ),
      ],
      submit: (context, values) async {
        final outcome = await guardedWrite<AppUser>(
          context,
          () => _service.updateName(values['name']!.trim()),
        );
        if (outcome case GuardedDone<AppUser>(:final value?)) {
          session.replaceUser(value);
        }
        return outcome;
      },
    );
    if (saved && mounted) _announce('Nom enregistré.');
  }

  Future<void> _editPhone() async {
    final session = context.read<SessionViewModel>();
    final saved = await showFieldSheet(
      context,
      title: 'Votre téléphone',
      intro: 'Format international, par exemple +33612345678. Laissez vide pour effacer le numéro.',
      fields: [
        SheetField(
          key: 'phone',
          label: 'Téléphone',
          placeholder: '+33612345678',
          initial: widget.user.phone ?? '',
          keyboardType: TextInputType.phone,
          maxLength: 32,
          autofillHints: const [AutofillHints.telephoneNumber],
        ),
      ],
      submit: (context, values) async {
        final phone = values['phone']!.trim();
        final outcome = await guardedWrite<AppUser>(
          context,
          () => _service.updatePhone(phone.isEmpty ? null : phone),
          reauth: true,
        );
        if (outcome case GuardedDone<AppUser>(:final value?)) {
          session.replaceUser(value);
        }
        return outcome;
      },
    );
    if (saved && mounted) _announce('Téléphone enregistré.');
  }

  Future<void> _editEmail() async {
    final requested = await showFieldSheet(
      context,
      title: 'Nouvelle adresse e-mail',
      intro: 'Un code à 6 chiffres sera envoyé à la nouvelle adresse. Vos autres appareils seront déconnectés au changement.',
      submitLabel: 'Envoyer le code',
      fields: [
        SheetField(
          key: 'email',
          label: 'Adresse e-mail',
          placeholder: 'nom@exemple.fr',
          keyboardType: TextInputType.emailAddress,
          maxLength: 254,
          autofillHints: const [AutofillHints.email],
          validator: _emailValidator,
        ),
      ],
      submit: (context, values) => guardedWrite<int>(
        context,
        () => _service.requestEmailChange(values['email']!.trim()),
        reauth: true,
      ),
    );
    if (!requested || !mounted) return;
    await _confirmEmail();
  }

  Future<void> _confirmEmail() async {
    final session = context.read<SessionViewModel>();
    final confirmed = await showFieldSheet(
      context,
      title: 'Code de confirmation',
      intro: 'Saisissez le code reçu à la nouvelle adresse. Il reste valable 15 minutes.',
      submitLabel: 'Confirmer',
      fields: [
        SheetField(
          key: 'code',
          label: 'Code à 6 chiffres',
          placeholder: '123456',
          keyboardType: TextInputType.number,
          maxLength: 6,
          autofillHints: const [AutofillHints.oneTimeCode],
          validator: (value) => RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
              ? null
              : 'Saisissez les 6 chiffres du code.',
        ),
      ],
      submit: (context, values) async {
        final outcome = await guardedWrite<AppUser>(
          context,
          () => _service.confirmEmailChange(values['code']!.trim()),
        );
        if (outcome case GuardedDone<AppUser>(:final value?)) {
          session.replaceUser(value);
        }
        return outcome;
      },
    );
    if (!mounted) return;
    if (confirmed) {
      _announce('Adresse e-mail modifiée.');
      return;
    }
    setState(
      () => _notice = 'Un changement d’adresse est en attente de confirmation.',
    );
  }

  Future<void> _cancelEmailChange() async {
    final outcome = await guardedWrite<bool>(context, () async {
      await _service.cancelEmailChange();
      return true;
    });
    if (!mounted) return;
    switch (outcome) {
      case GuardedDone():
        setState(() => _notice = null);
        _announce('Demande de changement annulée.');
      case GuardedRefused(:final message):
        setState(() => _failure = message);
      case GuardedCancelled():
        break;
    }
  }

  Future<String?> _upload(Uint8List bytes, String mimeType) async {
    final session = context.read<SessionViewModel>();
    final outcome = await guardedWrite<AppUser>(
      context,
      () => _service.uploadAvatar(bytes, mimeType: mimeType),
    );
    switch (outcome) {
      case GuardedDone<AppUser>(:final value?):
        session.replaceUser(value);
        return null;
      case GuardedRefused(:final message, :final fieldErrors):
        return fieldErrors['file']?.first ?? message;
      default:
        return null;
    }
  }

  Future<void> _removeAvatar() async {
    final session = context.read<SessionViewModel>();
    final confirmed = await confirmAction(
      context,
      title: 'Retirer la photo ?',
      message: 'Vos initiales remplaceront votre photo de profil.',
      confirmLabel: 'Retirer',
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _removing = true;
      _failure = null;
    });
    final outcome = await guardedWrite<AppUser>(context, _service.removeAvatar);
    if (!mounted) return;
    setState(() => _removing = false);
    switch (outcome) {
      case GuardedDone<AppUser>(:final value?):
        session.replaceUser(value);
      case GuardedRefused(:final message):
        setState(() => _failure = message);
      default:
        break;
    }
  }

  static String? _emailValidator(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'Adresse e-mail obligatoire.';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(trimmed)
        ? null
        : 'Adresse e-mail invalide.';
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<SessionViewModel>().user ?? widget.user;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      children: [
        Center(
          child: UserAvatar(
            name: user.name,
            avatarPath: user.avatarPath,
            size: 88,
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (_failure case final message?) ...[
          InlineMessage(message: message),
          const SizedBox(height: AppSpacing.md),
        ],
        if (_notice case final message?) ...[
          InlineMessage(message: message, tone: PillTone.warning),
          const SizedBox(height: AppSpacing.sm),
          AppButton(
            label: 'Annuler la demande',
            style: AppButtonStyle.outline,
            onPressed: _cancelEmailChange,
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        const SectionLabel(title: 'Informations'),
        RuledGroup(
          children: [
            NavTile(
              icon: Icons.person_outline_rounded,
              title: 'Nom',
              subtitle: user.name,
              onTap: _editName,
            ),
            NavTile(
              icon: Icons.mail_outline_rounded,
              title: 'Adresse e-mail',
              subtitle: user.emailVerified
                  ? user.email
                  : '${user.email} (non vérifiée)',
              onTap: _editEmail,
            ),
            NavTile(
              icon: Icons.phone_outlined,
              title: 'Téléphone',
              subtitle: user.phone ?? 'Non renseigné',
              onTap: _editPhone,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionLabel(title: 'Photo de profil'),
        ImageUploadZone(
          title: user.avatarPath == null
              ? 'Ajouter une photo'
              : 'Changer la photo',
          hint: 'JPEG, PNG ou WebP, 2 Mo au plus.',
          upload: _upload,
        ),
        if (user.avatarPath != null) ...[
          const SizedBox(height: AppSpacing.md),
          AppButton(
            label: 'Retirer la photo',
            style: AppButtonStyle.dangerOutline,
            loading: _removing,
            onPressed: _removeAvatar,
          ),
        ],
      ],
    );
  }
}
