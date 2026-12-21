import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_palette.dart';
import '../models/certificate_subject.dart';
import '../models/subject_option.dart';
import '../viewmodels/compliance_viewmodels.dart';

/// Objet d'une pièce : le nom résolu à la demande, sinon le type d'objet
/// seul (« Bail ») le temps de la lecture ou si elle échoue.
class const SubjectLabel({
  super.key,
  required final CertificateSubject subject,
  final bool withDetail = false,
  final TextStyle? style,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final resolver = context.read<SubjectLabelResolver>();
    final base =
        style ??
        Theme.of(context).textTheme.bodySmall
            ?.copyWith(color: context.palette.textMuted);
    return FutureBuilder<SubjectOption?>(
      future: resolver.resolve(subject),
      builder: (context, snapshot) {
        final option = snapshot.data;
        final text = option == null
            ? subject.kind.label
            : withDetail && option.detailOrNull != null
            ? '${option.short} · ${option.detailOrNull}'
            : option.short;
        return Text(text, style: base);
      },
    );
  }
}
