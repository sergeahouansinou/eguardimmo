import 'package:flutter/material.dart';

import '../../../../core/display/list_display_options.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/compact_row.dart';
import '../../../../core/widgets/register_row.dart';
import '../models/document_kinds.dart';
import '../models/folder_models.dart';

String piecesLabel(int count) => count == 1 ? '1 pièce' : '$count pièces';

class const FolderRow({
  super.key,
  required final FolderGroup group,
  required final DisplayMode mode,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final type = group.subject.type;
    if (mode == DisplayMode.compact) {
      return CompactRow(
        title: group.title,
        subtitle: group.subject.typeLabel,
        trailing: piecesLabel(group.count),
        onTap: onTap,
      );
    }
    return RegisterRow(
      icon: type?.icon ?? SubjectType.organization.icon,
      title: group.title,
      subtitle: group.subject.typeLabel,
      note: piecesLabel(group.count),
      status: Text(
        'Dernier dépôt le ${Formatters.dateLong(group.lastFiledAt.toLocal())}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      onTap: onTap,
    );
  }
}
