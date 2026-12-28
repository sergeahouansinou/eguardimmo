import 'package:eguardimmo/core/services/api_exception.dart';
import 'package:eguardimmo/core/state/async_view_model.dart';
import 'package:eguardimmo/core/state/load_state.dart';
import 'package:flutter_test/flutter_test.dart';

class _Parallel(final Future<String> Function() read)
    extends AsyncViewModel<String> {
  @override
  Future<String> fetch() => read();
}

const _refused = ApiException(statusCode: 404, message: 'Introuvable.');

void main() {
  test('un échec dans deux lectures parallèles donne le message', () async {
    final viewModel = _Parallel(() async {
      final (a, _) = await (
        Future.value('ok'),
        Future<String>.error(_refused),
      ).wait;
      return a;
    });

    await viewModel.load();

    expect(viewModel.state, isA<Failed<String>>());
    expect((viewModel.state as Failed<String>).message, 'Introuvable.');
  });

  test('même chose pour une liste de lectures', () async {
    final viewModel = _Parallel(() async {
      final values = await [
        Future<String>.error(_refused),
        Future.value('ok'),
      ].wait;
      return values.first;
    });

    await viewModel.load();

    expect((viewModel.state as Failed<String>).message, 'Introuvable.');
  });

  test('un bogue en parallèle remonte toujours', () async {
    final viewModel = _Parallel(() async {
      final (a, _) = await (
        Future.value('ok'),
        Future<String>.error(StateError('bogue')),
      ).wait;
      return a;
    });

    await expectLater(viewModel.load(), throwsA(isA<Error>()));
  });
}
