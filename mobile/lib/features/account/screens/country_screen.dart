import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/planche/planche.dart';
import '../../auth/models/auth_country.dart';
import '../../auth/viewmodels/auth_preferences_viewmodel.dart';
import '../utils/country_search.dart';
import '../widgets/account_scroll.dart';
import '../widgets/country_flag.dart';
import '../widgets/country_row.dart';

/// Maquette 34 : « Pays ».
class const CountryScreen({super.key}) extends StatefulWidget {
  @override
  State<CountryScreen> createState() => _CountryScreenState();
}

class _CountryScreenState() extends State<CountryScreen> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _pick(AuthCountry country) async {
    final preferences = context.read<AuthPreferencesViewModel>();
    await preferences.selectCountry(country);
    if (!mounted) return;
    final failure = preferences.error;
    if (failure != null) {
      showPlancheToast(context, failure, warning: true);
      return;
    }
    showPlancheToast(
      context,
      'Pays enregistré : ${country.name} (${country.currency})',
    );
  }

  @override
  Widget build(BuildContext context) {
    final current = context.watch<AuthPreferencesViewModel>().country;
    final matches = CountrySearch.filter(
      AuthCountries.prioritized,
      _query.text,
    );
    return PlancheScaffold(
      title: 'Pays',
      body: AccountScroll(
        pinned: PlancheSearchField(
          controller: _query,
          placeholder: 'Rechercher un pays…',
          label: 'Rechercher un pays',
          onChanged: (_) => setState(() {}),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              spacing: 10,
              children: [
                CountryFlag(code: current.code),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Pays actuel', style: PlancheText.t3),
                      Text(
                        '${current.name} · ${current.currency}',
                        style: PlancheText.t1,
                      ),
                    ],
                  ),
                ),
                PlancheBadge(label: current.dialCode, tone: PlancheTone.ok),
              ],
            ),
          ),
          const PlancheNote(
            text: 'Le pays détermine la devise affichée, l’indicatif téléphonique et le régime des baux proposés.',
            icon: PlancheIcons.infoCircle,
          ),
          const PlancheSectionHeader(title: 'Veuillez choisir votre pays'),
          if (matches.isEmpty)
            const PlancheEmpty(
              title: 'Aucun pays trouvé',
              message: 'Modifiez votre recherche.',
              icon: PlancheIcons.globe,
            )
          else
            PlancheList(
              children: [
                for (final country in matches)
                  CountryRow(
                    country: country,
                    selected: country.code == current.code,
                    onTap: () => _pick(country),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
