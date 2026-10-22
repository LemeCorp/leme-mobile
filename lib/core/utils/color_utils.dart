import 'dart:ui';

import '../theme/app_theme.dart';

/// Converte a cor escolhida pelo usuário ("#4CAF50") em [Color].
Color colorFromHex(String hex, {Color fallback = AppColors.latao}) {
  final normalized = hex.trim().replaceFirst('#', '');
  if (!RegExp(r'^[0-9A-Fa-f]{6}$').hasMatch(normalized)) return fallback;
  return Color(int.parse('FF$normalized', radix: 16));
}
