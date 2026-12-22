import 'package:eguardimmo/app.dart';
import 'package:eguardimmo/features/account/models/appearance_mode.dart';
import 'package:eguardimmo/features/account/services/appearance_service.dart';
import 'package:eguardimmo/features/account/viewmodels/appearance_viewmodel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _BrokenService() extends AppearanceService {
  @override
  Future<AppearanceMode> read() async =>
      throw const FormatException('lecture impossible');

  @override
  Future<void> save(AppearanceMode mode) async =>
      throw const FormatException('écriture impossible');
}

void main() {
  test('le choix est gardé sur l’appareil et relu au démarrage', () async {
    SharedPreferences.setMockInitialValues({});
    final viewModel = AppearanceViewModel(AppearanceService());
    expect(viewModel.mode, AppearanceMode.system);

    expect(await viewModel.select(AppearanceMode.dark), isTrue);

    final reloaded = AppearanceViewModel(AppearanceService());
    await reloaded.load();
    expect(reloaded.mode, AppearanceMode.dark);
  });

  test('un choix qui ne peut pas être gardé est signalé', () async {
    final viewModel = AppearanceViewModel(_BrokenService());

    expect(await viewModel.select(AppearanceMode.light), isFalse);
    expect(viewModel.mode, AppearanceMode.light);

    await viewModel.load();
    expect(viewModel.mode, AppearanceMode.light);
  });

  testWidgets('l’application suit l’apparence enregistrée', (tester) async {
    await initializeDateFormatting('fr_FR');
    SharedPreferences.setMockInitialValues({'appearance.mode': 'dark'});
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
  });

  testWidgets('sans choix, l’application suit l’appareil', (tester) async {
    await initializeDateFormatting('fr_FR');
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});

    await tester.pumpWidget(const App());
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
  });
}
