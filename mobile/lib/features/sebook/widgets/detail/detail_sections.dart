import 'package:flutter/material.dart';

import '../../../../core/utils/formatters.dart';
import '../../models/amenity.dart';
import '../../models/listing.dart';
import '../../models/listing_enums.dart';
import '../home/home_style.dart';
import 'detail_style.dart';

class const DetailSection({
  super.key,
  required final String title,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                height: 20 / 14,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class const DetailHost({super.key, required final String name})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Semantics(
        container: true,
        label: 'Proposé par $name',
        excludeSemantics: true,
        child: Row(
          spacing: 10,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: HomeColors.accentTint,
                shape: BoxShape.circle,
              ),
              child: Text(
                _initials(name),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: HomeColors.accentDark,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Proposé par',
                    style: TextStyle(
                      fontSize: 11,
                      height: 14 / 11,
                      color: HomeColors.muted,
                    ),
                  ),
                  Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: FontWeight.w600,
                      color: HomeColors.text,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _initials(String name) {
    final words = name.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    return words.take(2).map((w) => w.characters.first.toUpperCase()).join();
  }
}

class const DetailAmenities({super.key, required final List<String> amenities})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DetailSection(
      title: 'Ce que propose ce logement',
      children: [
        Wrap(
          runSpacing: 10,
          children: [
            for (final id in amenities)
              FractionallySizedBox(
                widthFactor: .5,
                child: Row(
                  spacing: 8,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        DetailIcons.amenity(id),
                        size: 18,
                        color: HomeColors.accentDark,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        Amenities.label(id),
                        style: const TextStyle(
                          fontSize: 13,
                          height: 18 / 13,
                          color: HomeColors.text,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class const DetailDescription({super.key, required final String text})
    extends StatefulWidget {
  @override
  State<DetailDescription> createState() => _DetailDescriptionState();
}

class _DetailDescriptionState() extends State<DetailDescription> {
  static const _style = TextStyle(
    fontSize: 13,
    height: 19 / 13,
    color: HomeColors.text2,
  );
  static const _lines = 3;
  bool _expanded = false;

  bool _overflows(double width, TextScaler scaler, TextDirection direction) {
    final painter = TextPainter(
      text: TextSpan(text: widget.text, style: _style),
      maxLines: _lines,
      textDirection: direction,
      textScaler: scaler,
    )..layout(maxWidth: width);
    final exceeded = painter.didExceedMaxLines;
    painter.dispose();
    return exceeded;
  }

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    return DetailSection(
      title: 'Description',
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final overflows = _overflows(box.maxWidth, scaler, direction);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.text,
                  maxLines: _expanded ? null : _lines,
                  overflow: _expanded ? null : TextOverflow.ellipsis,
                  style: _style,
                ),
                if (overflows)
                  TextButton(
                    onPressed: () => setState(() => _expanded = !_expanded),
                    style: TextButton.styleFrom(
                      foregroundColor: HomeColors.accentDark,
                      minimumSize: const Size(44, 44),
                      padding: EdgeInsets.zero,
                      alignment: Alignment.centerLeft,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                    child: Text(_expanded ? 'Réduire' : 'Lire la suite'),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class const DetailCharacteristics({
  super.key,
  required final ListingDetail listing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = listing.summary;
    final publishedAt = summary.publishedAt;
    return DetailSection(
      title: 'Caractéristiques',
      children: [
        _KeyValue('Référence', summary.ref),
        _KeyValue('Catégorie', summary.category.singular),
        _KeyValue(
          'Type d’annonce',
          summary.kind == ListingKind.longTerm
              ? 'Longue durée (au mois)'
              : 'Courte durée (à la nuit)',
        ),
        _KeyValue(
          'Capacité',
          '${summary.capacity} personne${summary.capacity > 1 ? 's' : ''}',
        ),
        if (publishedAt != null)
          _KeyValue('Publiée le', Formatters.dateLong(publishedAt.toLocal())),
      ],
    );
  }
}

class const DetailFinancials({super.key, required final ListingDetail listing})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final summary = listing.summary;
    final deposit = listing.deposit;
    final minNights = summary.minNights;
    final longTerm = summary.kind == ListingKind.longTerm;
    return DetailSection(
      title: 'Conditions financières',
      children: [
        _KeyValue(
          longTerm ? 'Loyer mensuel' : 'Tarif par nuit',
          Formatters.money(
            summary.price.minor,
            currency: summary.price.currency,
          ),
        ),
        if (deposit != null)
          _KeyValue(
            'Dépôt de garantie',
            Formatters.money(deposit.minor, currency: deposit.currency),
          ),
        if (minNights != null && !longTerm)
          _KeyValue(
            'Séjour minimum',
            '$minNights nuit${minNights > 1 ? 's' : ''}',
          ),
        _KeyValue('Politique d’annulation', listing.cancellationPolicy.label),
        _Note(
          icon: DetailIcons.note,
          text: listing.cancellationPolicy.description,
        ),
      ],
    );
  }
}

class const _KeyValue(final String label, final String value)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: box.maxWidth * .5),
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                color: HomeColors.muted,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                height: 18 / 13,
                fontWeight: FontWeight.w600,
                color: HomeColors.text,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _Note({required final IconData icon, required final String text})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        ExcludeSemantics(child: Icon(icon, size: 14, color: HomeColors.muted)),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12,
              height: 16 / 12,
              color: HomeColors.muted,
            ),
          ),
        ),
      ],
    );
  }
}

class const DetailLocation({
  super.key,
  required final String? address,
  required final VoidCallback onMap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final place = address;
    return DetailSection(
      title: 'Localisation',
      children: [
        if (place != null)
          Row(
            spacing: 6,
            children: [
              const ExcludeSemantics(
                child: Icon(
                  HomeIcons.pin,
                  size: 18,
                  color: HomeColors.accentDark,
                ),
              ),
              Expanded(
                child: Text(
                  place,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 18 / 13,
                    color: HomeColors.text2,
                  ),
                ),
              ),
            ],
          ),
        const _Note(
          icon: DetailIcons.lock,
          text: 'L’adresse exacte est communiquée par l’hôte après confirmation de la visite.',
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: onMap,
            icon: const Icon(DetailIcons.map, size: 16),
            label: const Text('Voir sur la carte'),
            style: TextButton.styleFrom(
              foregroundColor: HomeColors.accentDark,
              minimumSize: const Size(44, 44),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              textStyle: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
