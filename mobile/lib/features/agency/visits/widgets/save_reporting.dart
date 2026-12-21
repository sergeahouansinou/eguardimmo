import 'package:flutter/material.dart';

import '../viewmodels/guarded_writes.dart';

mixin SaveReporting<T extends StatefulWidget> on State<T> {
  String? writeError;

  Future<bool> report<R>(
    Future<SaveResult<R>> Function() action,
    String success,
  ) async {
    setState(() => writeError = null);
    final result = await action();
    if (!mounted) return false;
    switch (result) {
      case Saved<R>():
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
        return true;
      case SaveRefused<R>(:final message):
        setState(() => writeError = message);
      case SaveIgnored<R>():
        break;
    }
    return false;
  }
}
