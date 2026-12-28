import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/reauth/reauth_guard.dart';
import '../../../core/services/attachment_picker.dart';
import '../../../core/state/idempotent_writes.dart';
import '../../sebook/widgets/home/home_sheet.dart';
import '../../sebook/widgets/home/home_toast.dart';
import '../../spaces/widgets/reg_widgets.dart';
import '../../spaces/widgets/space_controls.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/payout_account.dart';
import '../viewmodels/payouts_viewmodel.dart';
import 'finance_format.dart';
import 'finance_kit.dart';
import 'payout_account_form.dart';

Future<void> showPayoutAccountSheet(
  BuildContext context,
  PayoutsViewModel viewModel, {
  required String? email,
}) => showHomeSheet<void>(
  context,
  builder: (_) => _AccountSheet(viewModel: viewModel, email: email),
);

enum _Step() {
  info,
  form,
  code,
}

class const _AccountSheet({
  required final PayoutsViewModel viewModel,
  required final String? email,
}) extends StatefulWidget {
  @override
  State<_AccountSheet> createState() => _AccountSheetState();
}

class _AccountSheetState() extends State<_AccountSheet> {
  static final RegExp _code = RegExp(r'^\d{6}$');

  final _iban = TextEditingController();
  final _bic = TextEditingController();
  final _holder = TextEditingController();
  final _codeField = TextEditingController();
  late _Step _step =
      widget.viewModel.board?.account?.liveRequest?.status ==
          PayoutRequestStatus.awaitingCode
      ? _Step.code
      : _Step.info;
  PickedAttachment? _proof;
  String? _error;
  bool _submitted = false;

  @override
  void dispose() {
    _iban.dispose();
    _bic.dispose();
    _holder.dispose();
    _codeField.dispose();
    super.dispose();
  }

  bool get _ibanOk => PayoutAccountInput.isValidIban(_iban.text);
  bool get _bicOk => PayoutAccountInput.isValidBic(_bic.text);
  bool get _holderOk => _holder.text.trim().isNotEmpty;
  bool get _proofOk => _proof != null;

  void _go(_Step step) => setState(() {
    _step = step;
    _error = null;
    _submitted = false;
  });

  Future<void> _pickProof() async {
    final picked = await context.read<AttachmentPicker>().pick(
      extensions: PayoutAccountInput.proofExtensions,
    );
    if (!mounted || picked.isEmpty) return;
    final file = picked.first;
    setState(() {
      if (file.bytes.length > PayoutAccountInput.maxProofBytes) {
        _proof = null;
        _error = 'Le justificatif dépasse 5 Mo.';
      } else {
        _proof = file;
        _error = null;
      }
    });
  }

  Future<void> _send() async {
    setState(() => _submitted = true);
    final proof = _proof;
    if (!_ibanOk || !_bicOk || !_holderOk || proof == null) {
      setState(
        () => _error =
            'Renseignez un IBAN valide, le titulaire et le justificatif.',
      );
      return;
    }
    setState(() => _error = null);
    final result = await widget.viewModel.requestChange(
      PayoutAccountInput(
        iban: _iban.text,
        bic: _bic.text,
        holderName: _holder.text,
        proof: proof,
      ),
      (action) => ReauthGuard.runWrite(context, action),
    );
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showHomeToast(context, 'Code envoyé par e-mail');
        _codeField.clear();
        _go(_Step.code);
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _confirm() async {
    final code = _codeField.text.trim();
    if (!_code.hasMatch(code)) {
      setState(() {
        _submitted = true;
        _error = 'Saisissez le code à 6 chiffres.';
      });
      return;
    }
    setState(() => _error = null);
    final result = await widget.viewModel.confirm(code);
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        showHomeToast(context, 'Demande transmise à l’agence');
        Navigator.of(context).pop();
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  Future<void> _backFromCode() async {
    final result = await widget.viewModel.withdraw();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        _go(_Step.form);
      case WriteRefused(:final message):
        setState(() => _error = message);
      case WriteIgnored():
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.viewModel,
      builder: (context, _) {
        final busy = widget.viewModel.busy;
        return SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 22, 10, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    'Compte de versement',
                    style: TextStyle(
                      fontSize: 17,
                      height: 24 / 17,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.text,
                    ),
                  ),
                ),
                ...switch (_step) {
                  _Step.info => _info(context),
                  _Step.form => _form(busy),
                  _Step.code => _codeStep(busy),
                },
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _info(BuildContext context) {
    final account = widget.viewModel.board?.account;
    final last4 = account?.currentLast4;
    final since = account?.activeSince;
    final cooling = account?.coolingUntil;
    final live = account?.liveRequest;
    return [
      if (account != null)
        Column(
          children: [
            _InfoRow('Compte actuel', last4 == null ? 'Aucun' : '•••• $last4'),
            if (since != null)
              _InfoRow('Actif depuis', FinanceFormat.longDate(since)),
            _InfoRow(
              'Délai de sécurité',
              cooling == null
                  ? 'Terminé'
                  : 'Jusqu’au ${FinanceFormat.longDate(cooling)}',
              color: cooling == null ? SpColors.okDark : null,
              last: true,
            ),
          ],
        ),
      if (live?.status == PayoutRequestStatus.pending)
        const NoteLine(
          icon: SpIcons.info,
          text: 'Changement en attente de validation par l’agence',
        )
      else
        const NoteLine(
          icon: SpIcons.info,
          text: 'Un changement de compte demande un justificatif, un code reçu par e-mail et la validation de l’agence ; il peut décaler le prochain virement de 2 jours.',
        ),
      if (live == null && account != null && account.canRequest)
        SpButton(
          label: 'Demander un changement',
          onPressed: () => _go(_Step.form),
        ),
      SpTextButton(
        label: 'Fermer',
        onPressed: () => Navigator.of(context).pop(),
      ),
    ];
  }

  List<Widget> _form(bool busy) => [
    PayoutAccountForm(
      iban: _iban,
      bic: _bic,
      holder: _holder,
      proofName: _proof?.name,
      error: _error,
      invalidIban: _submitted && !_ibanOk,
      invalidBic: _submitted && !_bicOk,
      invalidHolder: _submitted && !_holderOk,
      invalidProof: _submitted && !_proofOk,
      onPickProof: _pickProof,
    ),
    SpButton(
      label: 'Envoyer le code par e-mail',
      onPressed: busy ? null : _send,
    ),
    SpTextButton(
      label: 'Retour',
      onPressed: busy ? null : () => _go(_Step.info),
    ),
  ];

  List<Widget> _codeStep(bool busy) {
    final email = widget.email;
    return [
      Text(
        'Un code à 6 chiffres a été envoyé à ${email ?? 'votre adresse e-mail'}. Il est valable 15 minutes, 3 essais maximum.',
        style: TextStyle(
          fontSize: 12,
          height: 16 / 12,
          color: HomeColors.muted,
        ),
      ),
      FinanceCard(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: SizedBox(
          height: 46,
          child: Row(
            children: [
              SizedBox(
                width: 122,
                child: Text(
                  'Code de confirmation',
                  style: TextStyle(
                    fontSize: 13,
                    height: 20 / 13,
                    color: HomeColors.muted,
                  ),
                ),
              ),
              Expanded(
                child: Semantics(
                  label: 'Code de confirmation',
                  textField: true,
                  child: TextField(
                    controller: _codeField,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    autocorrect: false,
                    enableSuggestions: false,
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                      errorBorder: InputBorder.none,
                      focusedErrorBorder: InputBorder.none,
                      counterText: '',
                      hintText: '000000',
                      hintStyle: TextStyle(color: HomeColors.muted),
                      border: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      disabledBorder: InputBorder.none,
                      filled: false,
                      enabledBorder: _submitted && _error != null
                          ? UnderlineInputBorder(
                              borderSide: BorderSide(color: HomeColors.error),
                            )
                          : InputBorder.none,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      if (_error != null)
        Semantics(
          liveRegion: true,
          child: Text(
            _error!,
            style: TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: HomeColors.error,
            ),
          ),
        ),
      SpButton(label: 'Confirmer', onPressed: busy ? null : _confirm),
      SpTextButton(label: 'Retour', onPressed: busy ? null : _backFromCode),
    ];
  }
}

class const _InfoRow(
  final String label,
  final String value, {
  final Color? color,
  final bool last = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: last ? null : Border(bottom: BorderSide(color: SpColors.line)),
    ),
    child: FinanceKv(
      label: label,
      value: value,
      valueColor: color,
      padding: const EdgeInsets.symmetric(vertical: 9),
    ),
  );
}
