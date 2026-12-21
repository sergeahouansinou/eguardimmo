import '../../../../core/display/list_display_options.dart';
import '../models/document_kinds.dart';
import '../models/folder_models.dart';
import '../models/library_document.dart';

int _text(String a, String b) =>
    ListDisplaySpec.fold(a).compareTo(ListDisplaySpec.fold(b));

const _noSubject = 'aucun';

ListDisplaySpec<LibraryDocument> _documentsSpec(
  String screenId, {
  required bool bySubject,
}) => ListDisplaySpec<LibraryDocument>(
  screenId: screenId,
  defaultAscending: false,
  sorts: [
    SortOption(
      id: 'date',
      label: 'Date de dépôt',
      compare: (a, b) => a.createdAt.compareTo(b.createdAt),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.file.name, b.file.name),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'taille',
      label: 'Taille',
      compare: (a, b) => a.file.sizeBytes.compareTo(b.file.sizeBytes),
      ascendingLabel: 'Du plus léger au plus lourd',
      descendingLabel: 'Du plus lourd au plus léger',
    ),
    SortOption(
      id: 'type',
      label: 'Type de fichier',
      compare: (a, b) => a.file.mimeType.compareTo(b.file.mimeType),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
  ],
  filters: [
    FilterOption(
      id: 'nature',
      label: 'Nature',
      choices: [
        for (final kind in LibraryKind.values)
          FilterChoice(value: kind.key, label: kind.label),
      ],
      matches: (item, value) => item.kind.key == value,
    ),
    if (bySubject)
      FilterOption(
        id: 'rattachement',
        label: 'Rattaché à',
        choices: [
          for (final type in SubjectType.values)
            FilterChoice(value: type.key, label: type.label),
          const FilterChoice(value: _noSubject, label: 'Aucun rattachement'),
        ],
        matches: (item, value) => value == _noSubject
            ? item.subject == null
            : item.subject?.typeKey == value,
      ),
    FilterOption(
      id: 'analyse',
      label: 'Analyse antivirus',
      choices: [
        for (final status in ScanStatus.values)
          FilterChoice(value: status.key, label: status.label),
      ],
      matches: (item, value) => item.file.scanStatus.key == value,
    ),
  ],
  searchText: (item) => [item.file.name, item.description],
  searchHint: 'Nom ou description',
);

final documentsDisplay = _documentsSpec('agence.documents', bySubject: true);

final folderDocumentsDisplay = _documentsSpec(
  'agence.dossier',
  bySubject: false,
);

final foldersDisplay = ListDisplaySpec<FolderGroup>(
  screenId: 'agence.dossiers',
  sorts: [
    SortOption(
      id: 'nom',
      label: 'Nom',
      compare: (a, b) => _text(a.title, b.title),
      ascendingLabel: 'De A à Z',
      descendingLabel: 'De Z à A',
    ),
    SortOption(
      id: 'pieces',
      label: 'Nombre de pièces',
      compare: (a, b) => a.count.compareTo(b.count),
      ascendingLabel: 'Du moins fourni au plus fourni',
      descendingLabel: 'Du plus fourni au moins fourni',
    ),
    SortOption(
      id: 'recent',
      label: 'Dernier dépôt',
      compare: (a, b) => a.lastFiledAt.compareTo(b.lastFiledAt),
      ascendingLabel: 'Du plus ancien au plus récent',
      descendingLabel: 'Du plus récent au plus ancien',
    ),
  ],
  filters: [
    FilterOption(
      id: 'rattachement',
      label: 'Type de dossier',
      choices: [
        for (final type in SubjectType.values)
          FilterChoice(value: type.key, label: type.plural),
      ],
      matches: (item, value) => item.subject.typeKey == value,
    ),
  ],
  searchText: (item) => [item.title, item.subject.typeLabel],
  searchHint: 'Bien, bail, locataire, mandat',
);
