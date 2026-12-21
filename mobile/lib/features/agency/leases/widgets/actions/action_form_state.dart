import 'package:flutter/material.dart';

import '../../../../../core/state/idempotent_writes.dart';

DateTime dayOf(DateTime moment) =>
    DateTime(moment.year, moment.month, moment.day);

DateTime nextDay(DateTime day) => DateTime(day.year, day.month, day.day + 1);

DateTime previousDay(DateTime day) =>
    DateTime(day.year, day.month, day.day - 1);

mixin ActionFormState<T extends StatefulWidget> on State<T> {
  String? error;
  Map<String, List<String>> fieldErrors = const {};

  String? fieldError(String key) => fieldErrors[key]?.firstOrNull;

  void fail(String message) => setState(() {
    error = message;
    fieldErrors = const {};
  });

  Future<void> send(
    Future<WriteResult> Function() run,
    String success, {
    Future<void> Function(NavigatorState navigator)? onDone,
  }) async {
    setState(() {
      error = null;
      fieldErrors = const {};
    });
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await run();
    if (!mounted) return;
    switch (result) {
      case WriteDone():
        messenger.showSnackBar(SnackBar(content: Text(success)));
        if (onDone != null) {
          await onDone(navigator);
        } else {
          navigator.pop(true);
        }
      case WriteRefused(:final message, fieldErrors: final errors):
        setState(() {
          error = message;
          fieldErrors = errors;
        });
      case WriteIgnored():
        break;
    }
  }
}
