import 'package:flutter/material.dart';

import '../../../../core/routes/app_routes.dart';
import '../../forms/field_errors.dart';
import '../../ui/ag_dock.dart';
import '../../ui/ag_form.dart';
import '../../ui/ag_icons.dart';
import '../../ui/ag_pages.dart';
import '../models/place_draft.dart';
import '../viewmodels/place_form_controller.dart';
import '../widgets/place_fields_card.dart';
import '../widgets/place_form_parts.dart';

class const PlaceManualAddressScreen({
  super.key,
  required final PlaceAddressArgs args,
}) extends StatefulWidget {
  @override
  State<PlaceManualAddressScreen> createState() =>
      _PlaceManualAddressScreenState();
}

class _PlaceManualAddressScreenState() extends State<PlaceManualAddressScreen> {
  late final PlaceFormController _controller = PlaceFormController(
    widget.args.draft,
  )..attach();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openMap() async {
    if (widget.args.fromMap) {
      Navigator.of(context).pop();
      return;
    }
    final picked = await Navigator.pushNamed<Object?>(
      context,
      RouteName.agencyPlaceMap,
      arguments: PlaceAddressArgs(_controller.draft),
    );
    if (picked is PlaceDraft && mounted) Navigator.of(context).pop(picked);
  }

  void _use() {
    _controller.markTried();
    final draft = _controller.draft;
    if (draft.problems.isNotEmpty) return;
    Navigator.of(context).pop(draft);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _controller,
    builder: (context, _) {
      final missing = _controller.draft.missingCount;
      return AgSubPage(
        title: 'Saisir l’adresse',
        actions: [
          PlaceHeaderAction(
            label: 'Carte',
            icon: AgIcons.compass,
            onPressed: _openMap,
          ),
        ],
        dock: AgDock(
          children: [
            if (missing > 0)
              AgDockCount(
                value: '$missing',
                caption: missing > 1 ? 'champs requis' : 'champ requis',
              ),
            AgDockButton(
              label: 'Utiliser cette adresse',
              icon: AgIcons.save,
              onPressed: _use,
            ),
          ],
        ),
        body: AgSubPage.list(
          withDock: true,
          top: 6,
          spacing: 8,
          children: [
            PlaceQuickFill(controller: _controller, withLocation: false),
            const AgInfoBanner(
              text: 'La recherche ou la carte ne répond pas ? Saisissez l’adresse à la main.',
            ),
            PlaceFieldsCard(
              controller: _controller,
              errors: FieldErrors.none,
              withType: false,
            ),
          ],
        ),
      );
    },
  );
}
