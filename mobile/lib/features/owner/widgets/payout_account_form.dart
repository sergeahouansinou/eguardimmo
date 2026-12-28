import 'package:flutter/material.dart';

import '../../../core/utils/formatters.dart';
import '../../spaces/widgets/space_style.dart';
import '../models/payout_account.dart';
import 'finance_kit.dart';

/// Formulaire de demande de changement de compte : IBAN, BIC, titulaire, RIB.
class const PayoutAccountForm({
  super.key,
  required final TextEditingController iban,
  required final TextEditingController bic,
  required final TextEditingController holder,
  required final String? proofName,
  required final String? error,
  required final bool invalidIban,
  required final bool invalidBic,
  required final bool invalidHolder,
  required final bool invalidProof,
  required final VoidCallback onPickProof,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        FinanceCard(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Column(
            children: [
              _Field(
                label: 'Iban *',
                controller: iban,
                hint: 'FR76 …',
                invalid: invalidIban,
                capitalization: TextCapitalization.characters,
                keyboard: TextInputType.visiblePassword,
              ),
              const FinanceRule(),
              _Field(
                label: 'BIC',
                controller: bic,
                hint: 'Facultatif',
                invalid: invalidBic,
                capitalization: TextCapitalization.characters,
                keyboard: TextInputType.visiblePassword,
              ),
              const FinanceRule(),
              _Field(
                label: 'Titulaire du compte *',
                controller: holder,
                hint: 'Nom et prénom',
                invalid: invalidHolder,
                capitalization: TextCapitalization.words,
                keyboard: TextInputType.name,
              ),
              const FinanceRule(),
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    Text(
                      'Justificatif (RIB) *',
                      style: TextStyle(
                        fontSize: 13,
                        height: 20 / 13,
                        color: HomeColors.muted,
                      ),
                    ),
                    _ProofButton(
                      name: proofName,
                      invalid: invalidProof,
                      onTap: onPickProof,
                    ),
                    Text(
                      'PDF, JPG ou PNG · ${Formatters.fileSize(PayoutAccountInput.maxProofBytes)} maximum',
                      style: SpText.tiny,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              error!,
              style: TextStyle(
                fontSize: 12,
                height: 16 / 12,
                color: HomeColors.error,
              ),
            ),
          ),
      ],
    );
  }
}

class const _Field({
  required final String label,
  required final TextEditingController controller,
  required final String hint,
  required final bool invalid,
  required final TextCapitalization capitalization,
  required final TextInputType keyboard,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 46,
    child: Row(
      children: [
        SizedBox(
          width: 122,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              height: 20 / 13,
              color: HomeColors.muted,
            ),
          ),
        ),
        Expanded(
          child: Semantics(
            label: label.replaceAll(' *', ''),
            textField: true,
            child: TextField(
              controller: controller,
              textCapitalization: capitalization,
              keyboardType: keyboard,
              autocorrect: false,
              enableSuggestions: false,
              style: TextStyle(
                fontSize: 14,
                height: 20 / 14,
                color: invalid ? HomeColors.error : HomeColors.text,
              ),
              decoration: InputDecoration(
                isDense: true,
                contentPadding: EdgeInsets.zero,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                hintText: hint,
                hintStyle: TextStyle(color: HomeColors.muted),
                border: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                filled: false,
                enabledBorder: invalid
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
  );
}

class const _ProofButton({
  required final String? name,
  required final bool invalid,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: name == null ? 'Ajouter le RIB' : 'Remplacer le RIB : $name',
    excludeSemantics: true,
    child: Material(
      color: HomeColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: invalid ? HomeColors.error : HomeColors.control,
        ),
      ),
      child: InkWell(
        customBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 40),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              spacing: 8,
              children: [
                Icon(SpIcons.upload, size: 20, color: HomeColors.accentDark),
                Expanded(
                  child: Text(
                    name ?? 'Ajouter le RIB',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.accentDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
