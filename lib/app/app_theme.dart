import 'package:material_ui/material_ui.dart';

final appTheme = _buildTheme();

ThemeData _buildTheme() {
  const primary = Color(0xFF106854);
  const canvas = Color(0xFFF5F8F7);
  final scheme = ColorScheme.fromSeed(seedColor: primary).copyWith(
    primary: primary,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: const Color(0xFF192723),
    onSurfaceVariant: const Color(0xFF50605C),
    outlineVariant: const Color(0xFFD3DED9),
  );
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide(color: scheme.outlineVariant),
  );
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: canvas,
    appBarTheme: const AppBarThemeData(
      centerTitle: false,
      backgroundColor: canvas,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: scheme.surface,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: const BorderSide(color: primary, width: 2),
      ),
    ),
  );
}
