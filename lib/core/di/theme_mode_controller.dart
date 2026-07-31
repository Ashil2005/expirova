import 'package:flutter/material.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'theme_mode_controller.g.dart';

/// Holds the user-selected theme mode until persistent settings are introduced.
@Riverpod(keepAlive: true)
class ThemeModeController extends _$ThemeModeController {
  /// Defaults to the device preference to respect system accessibility choices.
  @override
  ThemeMode build() {
    return ThemeMode.system;
  }

  /// Updates the active theme without coupling widgets to persistence details.
  void setMode(ThemeMode mode) {
    state = mode;
  }
}
