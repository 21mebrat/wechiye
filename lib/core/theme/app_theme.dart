import 'package:material_ui/material_ui.dart';

const _seedColor = Colors.teal;

final appTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(seedColor: _seedColor),
);

final appDarkTheme = ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: _seedColor,
    brightness: Brightness.dark,
  ),
);
