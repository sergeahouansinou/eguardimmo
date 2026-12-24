import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../compliance/models/certificate.dart';
import '../../compliance/models/certificate_state.dart';
import '../../compliance/widgets/subject_label.dart';
import '../../org_ui/ag_badge.dart';
import '../../org_ui/ag_file_icons.dart';
import '../../org_ui/ag_style.dart';

AgTone certificateTone(CertificateState state) => switch (state) {
  CertificateState.valid => AgTone.ok,
  CertificateState.toRenew => AgTone.warn,
  CertificateState.expired => AgTone.error,
};

String certificateStateLabel(CertificateState state) => switch (state) {
  CertificateState.valid => 'Valide',
  CertificateState.toRenew => 'À renouveler',
  CertificateState.expired => 'Expiré',
};

String certificateDates(Certificate certificate) {
  final expires = certificate.expiresOn;
  final issued = 'Émis le ${Formatters.dateLong(certificate.issuedOn)}';
  if (expires == null) return '$issued · sans échéance';
  final verb = certificate.state == CertificateState.expired
      ? 'expiré le'
      : 'expire le';
  return '$issued · $verb ${Formatters.dateLong(expires)}';
}

/// Un certificat de l'onglet « Certificats » : type, statut, objet, référence
/// et dates.
class const CertificateTile({
  super.key,
  required final Certificate certificate,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final reference = certificate.reference;
    return Semantics(
      button: true,
      label: [
        certificate.type.label,
        certificateStateLabel(certificate.state),
        ?reference,
        certificateDates(certificate),
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: AgLayout.rowPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              Row(
                spacing: 6,
                children: [
                  Expanded(
                    child: Text(
                      certificate.type.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AgText.title,
                    ),
                  ),
                  AgBadge(
                    label: certificateStateLabel(certificate.state),
                    tone: certificateTone(certificate.state),
                  ),
                ],
              ),
              SubjectLabel(
                subject: certificate.subject,
                withDetail: true,
                style: AgText.caption,
              ),
              if (reference != null)
                Text('Réf. $reference', style: AgText.caption),
              Row(
                spacing: 4,
                children: [
                  const Icon(AgFileIcons.calendar, size: 14, color: AgC.muted),
                  Expanded(
                    child: Text(
                      certificateDates(certificate),
                      style: AgText.caption,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
