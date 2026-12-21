import '../../../../core/display/list_display_options.dart';
import '../models/certificate.dart';
import '../models/certificate_state.dart';
import '../models/certificate_subject.dart';
import '../models/certificate_type.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

/// Sans échéance : après toutes les autres en tri croissant.
int _expiry(Certificate a, Certificate b) {
  final left = a.expiresOn;
  final right = b.expiresOn;
  if (left == null || right == null) {
    if (left == right) return 0;
    return left == null ? 1 : -1;
  }
  return left.compareTo(right);
}

/// Les types viennent du référentiel de l'organisation : le filtre « Type »
/// n'existe qu'une fois ils sont chargés.
ListDisplaySpec<Certificate> certificatesDisplay(List<CertificateType> types) =>
    ListDisplaySpec<Certificate>(
      screenId: 'agence.conformite',
      sorts: [
        SortOption(
          id: 'echeance',
          label: 'Échéance',
          compare: _expiry,
          ascendingLabel: 'Les plus proches d’abord',
          descendingLabel: 'Les plus lointaines d’abord',
        ),
        SortOption(
          id: 'etat',
          label: 'État',
          compare: (a, b) => a.state.urgency.compareTo(b.state.urgency),
          ascendingLabel: 'Les plus urgentes d’abord',
          descendingLabel: 'Les plus saines d’abord',
        ),
        SortOption(
          id: 'emission',
          label: 'Émission',
          compare: (a, b) => a.issuedOn.compareTo(b.issuedOn),
          ascendingLabel: 'Les plus anciennes d’abord',
          descendingLabel: 'Les plus récentes d’abord',
        ),
        SortOption(
          id: 'type',
          label: 'Type',
          compare: (a, b) => _text(a.type.label, b.type.label),
          ascendingLabel: 'De A à Z',
          descendingLabel: 'De Z à A',
        ),
      ],
      filters: [
        FilterOption(
          id: 'etat',
          label: 'État',
          choices: [
            for (final state in CertificateState.values)
              FilterChoice(value: state.key, label: state.label),
          ],
          matches: (item, value) => item.state.key == value,
        ),
        FilterOption(
          id: 'type',
          label: 'Type',
          choices: [
            for (final type in types)
              FilterChoice(value: type.id, label: type.label),
          ],
          matches: (item, value) => item.type.id == value,
        ),
        FilterOption(
          id: 'objet',
          label: 'Objet',
          choices: [
            for (final kind in SubjectKind.values)
              FilterChoice(value: kind.key, label: kind.label),
          ],
          matches: (item, value) => item.subject.kind.key == value,
        ),
      ],
      searchText: (item) => [
        item.type.label,
        item.reference,
        item.issuer?.name,
        item.subject.kind.label,
      ],
      searchHint: 'Type, référence, émetteur',
    );
