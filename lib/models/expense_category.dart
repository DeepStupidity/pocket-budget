import 'package:material_ui/material_ui.dart';

/// Curated spending categories for Pocket Budget.
enum ExpenseCategory {
  food(
    label: 'Food',
    icon: Icons.restaurant_rounded,
    lightAccent: Color(0xFF0F766E),
    darkAccent: Color(0xFF2DD4BF),
    lightBadge: Color(0xFFCCFBF1),
    darkBadge: Color(0xFF0D3D38),
  ),
  transport(
    label: 'Transport',
    icon: Icons.directions_car_rounded,
    lightAccent: Color(0xFF2563EB),
    darkAccent: Color(0xFF60A5FA),
    lightBadge: Color(0xFFDBEAFE),
    darkBadge: Color(0xFF172554),
  ),
  bills(
    label: 'Bills',
    icon: Icons.receipt_long_rounded,
    lightAccent: Color(0xFFD97706),
    darkAccent: Color(0xFFFBBF24),
    lightBadge: Color(0xFFFEF3C7),
    darkBadge: Color(0xFF33250B),
  ),
  shopping(
    label: 'Shopping',
    icon: Icons.shopping_bag_rounded,
    lightAccent: Color(0xFF7C3AED),
    darkAccent: Color(0xFFA78BFA),
    lightBadge: Color(0xFFEDE9FE),
    darkBadge: Color(0xFF2E1065),
  ),
  health(
    label: 'Health',
    icon: Icons.medical_services_rounded,
    lightAccent: Color(0xFFE11D48),
    darkAccent: Color(0xFFFB7185),
    lightBadge: Color(0xFFFFE4E6),
    darkBadge: Color(0xFF4C0519),
  ),
  other(
    label: 'Other',
    icon: Icons.category_rounded,
    lightAccent: Color(0xFF475569),
    darkAccent: Color(0xFF94A3B8),
    lightBadge: Color(0xFFF1F5F9),
    darkBadge: Color(0xFF1E293B),
  );

  const ExpenseCategory({
    required this.label,
    required this.icon,
    required this._lightAccent,
    required this._darkAccent,
    required this._lightBadge,
    required this._darkBadge,
  });

  final String label;
  final IconData icon;
  final Color _lightAccent;
  final Color _darkAccent;
  final Color _lightBadge;
  final Color _darkBadge;

  Color accentColor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkAccent : _lightAccent;

  Color badgeColor(Brightness brightness) =>
      brightness == Brightness.dark ? _darkBadge : _lightBadge;

  String get storageKey => name;

  static ExpenseCategory fromStorageKey(String? key) {
    if (key == null) return ExpenseCategory.other;
    for (final category in ExpenseCategory.values) {
      if (category.name == key) {
        return category;
      }
    }
    return ExpenseCategory.other;
  }
}
