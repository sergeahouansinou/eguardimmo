import '../../../../core/display/list_display_options.dart';
import '../models/register_contact.dart';
import '../models/register_document.dart';
import '../models/register_insurance.dart';
import '../models/register_notice.dart';

int _text(String? a, String? b) =>
    ListDisplaySpec.fold(a ?? '').compareTo(ListDisplaySpec.fold(b ?? ''));

int _optionalDate(DateTime? a, DateTime? b) {
  if (a == null || b == null) {
    if (a == b) return 0;
    return a == null ? 1 : -1;
  }
  return a.compareTo(b);
}

bool _isCraftsman(RegisterContact c) => c.hasSemantic('craftsman');

bool _isSyndic(RegisterContact c) => c.hasSemantic('syndic');

final contactsDisplay = ListDisplaySpec<RegisterContact>(
  screenId: 'agence.registre.contacts',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.displayName, b.displayName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'profession',
      label: 'Profession',
      compare: (a, b) => _text(a.profession, b.profession),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'categorie',
      label: 'Catégorie',
      choices: const [
        FilterChoice(value: 'craftsman', label: 'Artisans'),
        FilterChoice(value: 'syndic', label: 'Syndics'),
        FilterChoice(value: 'guarantor', label: 'Cautions'),
        FilterChoice(value: 'other', label: 'Autres'),
      ],
      matches: (item, value) => switch (value) {
        'craftsman' => _isCraftsman(item),
        'syndic' => _isSyndic(item),
        'guarantor' => item.isGuarantor,
        _ => !_isCraftsman(item) && !_isSyndic(item) && !item.isGuarantor,
      },
    ),
    FilterOption(
      id: 'nature',
      label: 'Nature',
      choices: [
        for (final kind in RegisterContactKind.values)
          FilterChoice(value: kind.name, label: kind.label),
      ],
      matches: (item, value) => item.kind.name == value,
    ),
  ],
  searchText: (item) => [
    item.displayName,
    item.profession,
    item.phone,
    item.email,
    item.categoriesText,
    item.propertyLabel,
  ],
  searchHint: 'Nom, profession, téléphone, e-mail',
);

final insurancesDisplay = ListDisplaySpec<RegisterInsurance>(
  screenId: 'agence.registre.assurances',
  sorts: [
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.tenantsText, b.tenantsText),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'echeance',
      label: 'Fin de validité',
      compare: (a, b) => _optionalDate(a.endsOn, b.endsOn),
      ascendingLabel: 'Les plus proches d’abord',
      descendingLabel: 'Les plus lointaines d’abord',
    ),
    SortOption(
      id: 'bien',
      label: 'Immeuble',
      compare: (a, b) {
        final byProperty = _text(a.propertyName, b.propertyName);
        return byProperty != 0
            ? byProperty
            : _text(a.unitReference, b.unitReference);
      },
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'État',
      choices: [
        for (final state in RegisterInsuranceState.values)
          FilterChoice(value: state.name, label: state.label),
      ],
      matches: (item, value) => item.state.name == value,
    ),
    FilterOption(
      id: 'depot',
      label: 'Dépôt',
      choices: const [
        FilterChoice(value: 'pending', label: 'Dépôt à traiter'),
        FilterChoice(value: 'rejected', label: 'Dépôt refusé'),
      ],
      matches: (item, value) =>
          value == 'pending' ? item.pendingSubmission : item.rejected,
    ),
  ],
  searchText: (item) => [
    item.tenantsText,
    item.leaseReference,
    item.unitReference,
    item.propertyName,
    item.insurer,
  ],
  searchHint: 'Locataire, lot, immeuble, assureur',
);

final noticesDisplay = ListDisplaySpec<RegisterNotice>(
  screenId: 'agence.registre.preavis',
  sorts: [
    SortOption(
      id: 'depart',
      label: 'Départ',
      compare: (a, b) => _optionalDate(a.departureOn, b.departureOn),
      ascendingLabel: 'Les plus proches d’abord',
      descendingLabel: 'Les plus lointains d’abord',
    ),
    SortOption(
      id: 'reception',
      label: 'Réception',
      compare: (a, b) => _optionalDate(a.receivedOn, b.receivedOn),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'locataire',
      label: 'Locataire',
      compare: (a, b) => _text(a.tenantsText, b.tenantsText),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'etat',
      label: 'État',
      choices: [
        for (final state in RegisterNoticeState.values)
          FilterChoice(value: state.name, label: state.label),
      ],
      matches: (item, value) => item.state.name == value,
    ),
    FilterOption(
      id: 'donne',
      label: 'Donné par',
      choices: const [
        FilterChoice(value: 'tenant', label: 'Le locataire'),
        FilterChoice(value: 'landlord', label: 'Le bailleur'),
      ],
      matches: (item, value) => item.givenBy == value,
    ),
  ],
  searchText: (item) => [
    item.tenantsText,
    item.leaseReference,
    item.unitReference,
    item.propertyName,
    item.mandant?.displayName,
  ],
  searchHint: 'Locataire, bail, lot, immeuble',
);

final documentsDisplay = ListDisplaySpec<RegisterDocument>(
  screenId: 'agence.registre.documents',
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'depose',
      label: 'Date de dépôt',
      compare: (a, b) => a.createdAt.compareTo(b.createdAt),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.fileName, b.fileName),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'taille',
      label: 'Taille',
      compare: (a, b) => a.sizeBytes.compareTo(b.sizeBytes),
      ascendingLabel: 'Du plus petit au plus grand',
      descendingLabel: 'Du plus grand au plus petit',
    ),
  ],
  filters: [
    FilterOption(
      id: 'type',
      label: 'Type',
      choices: [
        for (final kind in RegisterDocumentKind.values)
          FilterChoice(value: kind.key, label: kind.label),
      ],
      matches: (item, value) => item.kind.key == value,
    ),
    FilterOption(
      id: 'partage',
      label: 'Partage',
      choices: const [
        FilterChoice(value: 'internal', label: 'Interne'),
        FilterChoice(value: 'mandant', label: 'Partagé au mandant'),
        FilterChoice(value: 'tenant', label: 'Partagé au locataire'),
      ],
      matches: (item, value) {
        final sharing = item.sharing;
        if (sharing == null) return false;
        return switch (value) {
          'mandant' => sharing.mandant,
          'tenant' => sharing.tenant,
          _ => !sharing.mandant && !sharing.tenant,
        };
      },
    ),
    FilterOption(
      id: 'analyse',
      label: 'Analyse',
      choices: [
        for (final status in RegisterScanStatus.values)
          FilterChoice(value: status.name, label: status.label),
      ],
      matches: (item, value) => item.scanStatus.name == value,
    ),
  ],
  searchText: (item) => [
    item.fileName,
    item.description,
    item.subjectLabel,
    item.kind.label,
  ],
  searchHint: 'Nom, description, rattachement',
);
