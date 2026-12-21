import 'package:flutter/widgets.dart';

class const AgencyMenuEntry({
  required final String title,
  required final String subtitle,
  required final IconData icon,
  required final String route,
}) {}

class const AgencyMenuDomain({
  required final String id,
  required final String title,
  required final List<AgencyMenuEntry> entries,
}) {}
