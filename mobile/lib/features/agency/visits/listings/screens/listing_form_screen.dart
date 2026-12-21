import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../../core/routes/app_routes.dart';
import '../../../../../core/utils/formatters.dart';
import '../../../../../core/widgets/app_text_field.dart';
import '../../../../../core/widgets/async_body.dart';
import '../../../../../core/widgets/sub_page_scaffold.dart';
import '../../../forms/field_errors.dart';
import '../../../forms/form_page.dart';
import '../../../forms/number_input.dart';
import '../../../forms/select_field.dart';
import '../../../shared/remote_picker.dart';
import '../../viewmodels/guarded_writes.dart';
import '../../widgets/visit_form_fields.dart';
import '../models/city_option.dart';
import '../models/listing.dart';
import '../models/listing_draft.dart';
import '../models/listing_enums.dart';
import '../models/listing_form_args.dart';
import '../viewmodels/listing_errors.dart';
import '../viewmodels/listing_form_viewmodel.dart';
import '../widgets/listing_choice_fields.dart';

class const ListingFormScreen({super.key, required final ListingFormArgs args})
    extends StatefulWidget {
  @override
  State<ListingFormScreen> createState() => _ListingFormScreenState();
}

class _ListingFormScreenState() extends State<ListingFormScreen> {
  static const _shown = {
    'title',
    'description',
    'city_id',
    'neighbourhood',
    'price_minor',
    'deposit_minor',
    'capacity',
    'area_m2',
    'rooms',
    'amenities',
    'min_nights',
  };

  Listing? get _listing => widget.args.listing;

  late ListingKind _kind = _listing?.kind ?? ListingKind.shortStay;
  late ListingCategory _category =
      _listing?.category ?? ListingCategory.apartment;
  late CancellationPolicy _policy =
      _listing?.cancellationPolicy ?? CancellationPolicy.moderate;
  late final Set<Amenity> _amenities = {...?_listing?.amenities};
  late String? _cityId = _listing?.cityId;
  late String? _cityLabel = _listing?.city?.label;
  late final _title = TextEditingController(text: _listing?.title);
  late final _description = TextEditingController(text: _listing?.description);
  late final _neighbourhood = TextEditingController(
    text: _listing?.neighbourhood,
  );
  late final _capacity = TextEditingController(
    text: _listing?.capacity?.toString(),
  );
  late final _area = TextEditingController(text: _listing?.areaM2?.toString());
  late final _rooms = TextEditingController(text: _listing?.rooms?.toString());
  late final _minNights = TextEditingController(
    text: '${_listing?.minNights ?? 1}',
  );
  late final TextEditingController _price = TextEditingController();
  late final TextEditingController _deposit = TextEditingController();
  bool _amountsRead = false;
  FieldErrors _errors = FieldErrors.none;
  String? _general;

  @override
  void dispose() {
    for (final controller in [
      _title,
      _description,
      _neighbourhood,
      _capacity,
      _area,
      _rooms,
      _minNights,
      _price,
      _deposit,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _readAmounts(String currency) {
    if (_amountsRead) return;
    _amountsRead = true;
    final decimals = Formatters.decimalsFor(currency);
    if (_listing?.price case final price?) {
      _price.text = NumberInput.minorToText(price.minor, decimals: decimals);
    }
    if (_listing?.deposit case final deposit?) {
      _deposit.text = NumberInput.minorToText(
        deposit.minor,
        decimals: decimals,
      );
    }
  }

  String? _orNull(TextEditingController controller) {
    final text = controller.text.trim();
    return text.isEmpty ? null : text;
  }

  ({int? value, bool invalid}) _whole(TextEditingController controller) {
    final text = controller.text.trim();
    if (text.isEmpty) return (value: null, invalid: false);
    final value = NumberInput.integer(text);
    return (value: value, invalid: value == null);
  }

  Future<void> _submit(ListingFormViewModel viewModel, String currency) async {
    final decimals = Formatters.decimalsFor(currency);
    final price = NumberInput.minor(_price.text, decimals: decimals);
    final deposit = NumberInput.minor(_deposit.text, decimals: decimals);
    final capacity = _whole(_capacity);
    final area = _whole(_area);
    final rooms = _whole(_rooms);
    final nights = _whole(_minNights);
    final shortStay = _kind == ListingKind.shortStay;
    final problems = ListingRules.check(
      title: _title.text,
      description: _description.text,
      neighbourhood: _neighbourhood.text,
      priceInvalid: _price.text.trim().isNotEmpty && price == null,
      priceMinor: price,
      depositInvalid: _deposit.text.trim().isNotEmpty && deposit == null,
      depositMinor: deposit,
      capacity: capacity.value,
      areaM2: area.value,
      rooms: rooms.value,
      minNights: nights.value,
      shortStay: shortStay,
    );
    for (final entry in {
      'capacity': capacity.invalid,
      'area_m2': area.invalid,
      'rooms': rooms.invalid,
      'min_nights': shortStay && nights.invalid,
    }.entries) {
      if (entry.value) problems[entry.key] = 'Nombre entier attendu.';
    }
    if (problems.isNotEmpty) {
      setState(() {
        _errors = FieldErrors({
          for (final entry in problems.entries) entry.key: [entry.value],
        });
        _general = null;
      });
      return;
    }
    setState(() {
      _errors = FieldErrors.none;
      _general = null;
    });
    final result = await viewModel.save(
      ListingDraft(
        kind: _kind,
        category: _category,
        cancellationPolicy: _policy,
        title: _orNull(_title),
        description: _orNull(_description),
        cityId: _cityId,
        neighbourhood: _orNull(_neighbourhood),
        priceMinor: price,
        depositMinor: deposit,
        capacity: capacity.value,
        areaM2: area.value,
        rooms: rooms.value,
        amenities: [
          for (final amenity in Amenity.values)
            if (_amenities.contains(amenity)) amenity,
        ],
        minNights: nights.value ?? 1,
      ),
    );
    if (!mounted) return;
    switch (result) {
      case Saved<Listing>():
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Annonce enregistrée.')));
        Navigator.of(context).pop(true);
      case SaveRefused<Listing>(
        :final message,
        :final fieldErrors,
        :final code,
      ):
        final cityProblem = code == ListingErrors.cityInvalid;
        final errors = cityProblem
            ? FieldErrors({
                ...fieldErrors,
                'city_id': [message],
              })
            : FieldErrors(fieldErrors);
        setState(() {
          _errors = errors;
          _general = cityProblem
              ? null
              : fieldErrors.isEmpty
              ? message
              : errors.unclaimed(_shown);
        });
      case SaveIgnored<Listing>():
        break;
    }
  }

  Widget _numberField(
    String label,
    String placeholder,
    TextEditingController controller,
    String key,
  ) => AppTextField(
    label: label,
    placeholder: placeholder,
    controller: controller,
    keyboardType: TextInputType.number,
    errorText: _errors.of(key),
    textInputAction: TextInputAction.next,
  );

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ListingFormViewModel>();
    final currency = viewModel.state.dataOrNull;
    final title = viewModel.isEdit ? 'Modifier l’annonce' : 'Nouvelle annonce';
    if (currency == null) {
      return SubPageScaffold(
        title: title,
        fallbackRoute: RouteName.agencyListingsHome,
        body: AsyncBody<String>(
          state: viewModel.state,
          onRetry: viewModel.load,
          builder: (context, _) => const SizedBox.shrink(),
        ),
      );
    }
    _readAmounts(currency);
    final unit = _kind.unitLabel;
    return FormPage(
      title: title,
      fallbackRoute: RouteName.agencyListingsHome,
      busy: viewModel.busy,
      error: _general,
      onSubmit: () => unawaited(_submit(viewModel, currency)),
      children: [
        const FormGroupTitle('Type de location'),
        if (viewModel.isEdit)
          Text(
            '${_kind.label} (le type ne change plus après la création)',
            style: Theme.of(context).textTheme.bodyMedium,
          )
        else
          ChoiceGroup<ListingKind>(
            label: 'Type',
            options: ListingKind.values,
            selected: _kind,
            labelOf: (kind) => kind.label,
            onChanged: (kind) => setState(() => _kind = kind),
          ),
        ChoiceGroup<ListingCategory>(
          label: 'Catégorie',
          options: ListingCategory.values,
          selected: _category,
          labelOf: (category) => category.label,
          onChanged: (category) => setState(() => _category = category),
        ),
        const FormGroupTitle('Présentation'),
        AppTextField(
          label: 'Titre',
          placeholder: 'Studio lumineux près du marché',
          controller: _title,
          maxLength: ListingDraft.titleMax,
          errorText: _errors.of('title'),
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'Description',
          placeholder: 'Décrivez le logement, le quartier, les alentours',
          controller: _description,
          maxLines: 5,
          maxLength: ListingDraft.descriptionMax,
          keyboardType: TextInputType.multiline,
          errorText: _errors.of('description'),
        ),
        const FormGroupTitle('Localisation'),
        RemotePickerField<CityOption>(
          label: 'Ville',
          valueLabel: _cityLabel,
          placeholder: 'Rechercher une ville (2 lettres minimum)',
          clearable: true,
          errorText: _errors.of('city_id'),
          search: (query) async => [
            for (final city in await viewModel.searchCities(query))
              SelectOption(value: city, label: city.label, hint: city.country),
          ],
          onChanged: (option) => setState(() {
            _cityId = option?.value.id;
            _cityLabel = option?.value.label;
          }),
        ),
        AppTextField(
          label: 'Quartier',
          placeholder: 'Croix-Rousse',
          controller: _neighbourhood,
          maxLength: ListingDraft.neighbourhoodMax,
          errorText: _errors.of('neighbourhood'),
          textInputAction: TextInputAction.next,
        ),
        const FormGroupTitle('Tarif'),
        AppTextField(
          label: 'Prix $unit ($currency)',
          placeholder: Formatters.decimalsFor(currency) == 0
              ? '25000'
              : '75,50',
          controller: _price,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errors.of('price_minor'),
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          label: 'Dépôt de garantie ($currency)',
          placeholder: Formatters.decimalsFor(currency) == 0 ? '50000' : '200',
          controller: _deposit,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          errorText: _errors.of('deposit_minor'),
          textInputAction: TextInputAction.next,
        ),
        if (_kind == ListingKind.shortStay)
          _numberField('Nuits minimum', '1', _minNights, 'min_nights'),
        const FormGroupTitle('Logement'),
        _numberField(
          'Capacité d’accueil (personnes)',
          '4',
          _capacity,
          'capacity',
        ),
        _numberField('Surface (m²)', '45', _area, 'area_m2'),
        _numberField('Nombre de pièces', '2', _rooms, 'rooms'),
        AmenityPicker(
          selected: _amenities,
          errorText: _errors.of('amenities'),
          onToggle: (amenity) => setState(() {
            if (!_amenities.remove(amenity)) _amenities.add(amenity);
          }),
        ),
        ChoiceGroup<CancellationPolicy>(
          label: 'Politique d’annulation',
          options: CancellationPolicy.values,
          selected: _policy,
          labelOf: (policy) => policy.label,
          onChanged: (policy) => setState(() => _policy = policy),
        ),
        Text(_policy.hint, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
