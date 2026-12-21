import '../money_route_names.dart';

abstract final class ChargesRoutes() {
  static const expenseRegister = '${MoneyRoutes.expenses}/registre';
  static const expense = '${MoneyRoutes.expenses}/fiche';
  static const expenseNew = '${MoneyRoutes.expenses}/nouvelle';

  static const keys = '${MoneyRoutes.exercises}/cles';
  static const exercise = '${MoneyRoutes.exercises}/exercice';
  static const exerciseNew = '${MoneyRoutes.exercises}/nouvel-exercice';
  static const statements = '${MoneyRoutes.exercises}/decomptes';
  static const statement = '${MoneyRoutes.exercises}/decompte';
}
