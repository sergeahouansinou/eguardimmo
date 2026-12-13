class const AppClock({final DateTime Function() read = DateTime.now}) {
  DateTime now() => read();
}
