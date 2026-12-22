import 'dart:async';

import 'package:flutter/material.dart';

import '../../maintenance/models/form_references.dart';
import '../../maintenance/services/maintenance_catalog_service.dart';
import '../../maintenance/viewmodels/unit_search_viewmodel.dart';
import '../../shared/planche/planche.dart';

Future<NatureTerm?> pickNature(
  BuildContext context,
  List<NatureTerm> natures,
  NatureTerm? current,
) => showPlancheSheet<NatureTerm>(
  context,
  maxHeightFactor: .7,
  builder: (sheet) => SafeArea(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PlancheSheetTitle('Nature de la demande'),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final nature in natures)
                  PlancheSheetOption(
                    label: nature.label,
                    icon: PlancheIcons.tag,
                    selected: nature.id == current?.id,
                    onTap: () => Navigator.of(sheet).pop(nature),
                  ),
              ],
            ),
          ),
        ),
      ],
    ),
  ),
);

Future<UnitOption?> pickUnit(
  BuildContext context,
  MaintenanceCatalogService catalog,
  String organization,
  UnitOption? current,
) => showPlancheSheet<UnitOption>(
  context,
  maxHeightFactor: .8,
  builder: (sheet) => _UnitSheet(catalog, organization, current),
);

class const _UnitSheet(
  final MaintenanceCatalogService catalog,
  final String organization,
  final UnitOption? current,
) extends StatefulWidget {
  @override
  State<_UnitSheet> createState() => _UnitSheetState();
}

class _UnitSheetState() extends State<_UnitSheet> {
  late final UnitSearchViewModel _units = UnitSearchViewModel(
    widget.catalog,
    widget.organization,
  )..addListener(_refresh);
  final _query = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    unawaited(_units.search(''));
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _query.dispose();
    _units.dispose();
    super.dispose();
  }

  void _refresh() => setState(() {});

  void _onQuery(String text) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => unawaited(_units.search(text)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PlancheSheetTitle('Sélectionner un lot'),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: PlancheSearchField(
              controller: _query,
              hint: 'Référence du lot ou du bien…',
              semanticLabel: 'Rechercher un lot',
              onChanged: _onQuery,
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  for (final unit in _units.items)
                    PlancheSheetOption(
                      label: unit.reference,
                      sub: unit.propertyName,
                      icon: PlancheIcons.building,
                      selected: unit.id == widget.current?.id,
                      onTap: () => Navigator.of(context).pop(unit),
                    ),
                  if (_units.failure != null)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        spacing: 6,
                        children: [
                          PlancheNote(
                            text: _units.failure!,
                            icon: PlancheIcons.warning,
                            color: PlancheColors.error,
                          ),
                          PlancheTextButton(
                            label: 'Réessayer',
                            onPressed: () => unawaited(_units.retry()),
                          ),
                        ],
                      ),
                    )
                  else if (_units.loading)
                    const Padding(
                      padding: EdgeInsets.all(16),
                      child: SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (_units.items.isEmpty)
                    const PlancheEmpty(
                      title: 'Aucun lot trouvé',
                      message: 'Modifiez la recherche.',
                      icon: PlancheIcons.building,
                    )
                  else if (_units.hasMore)
                    PlancheTextButton(
                      label: 'Afficher plus de lots',
                      onPressed: () => unawaited(_units.loadMore()),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
