import 'package:flutter/material.dart';

/// Shared semantic colours that sit above [ColorScheme].
///
/// Keep product/provider/status colours here instead of scattering raw
/// `Color(0x...)` literals across feature pages. The [ColorScheme] remains
/// the source of truth for surfaces and text; this file owns stable semantic
/// accents such as provider badges, risk labels, plan status, and token usage.
class AppColors {
  AppColors._();

  static const primaryBlue = Color(0xFF1A73E8);
  static const primaryBlueDark = Color(0xFF4A9EFF);

  static const success = Color(0xFF2E7D32);
  static const warning = Color(0xFFF9A825);
  static const warningHigh = Color(0xFFE65100);
  static const riskMedium = Color(0xFFE07B00);
  static const ratingStar = Color(0xFFFFB300);

  static const _providerColors = <String, Color>{
    'deepseek': Color(0xFF4A90E2),
    'openai': Color(0xFF10A37F),
    'anthropic': Color(0xFFD97706),
    'google': Color(0xFF4285F4),
    'openrouter': Color(0xFF6366F1),
    'minimax': Color(0xFF7C3AED),
    'qwen': Color(0xFFFF6A00),
    'siliconflow': Color(0xFF0EA5E9),
    'custom': Color(0xFF6B7280),
  };

  static const _providerLabels = <String, String>{
    'deepseek': 'DeepSeek',
    'openai': 'OpenAI',
    'anthropic': 'Anthropic',
    'google': 'Google',
    'openrouter': 'OpenRouter',
    'minimax': 'MiniMax',
    'qwen': 'Qwen',
    'siliconflow': 'SiliconFlow',
    'custom': 'Custom',
  };

  static Color provider(String provider) {
    return _providerColors[provider.toLowerCase()] ??
        _providerColors['custom']!;
  }

  static String providerLabel(String provider) {
    final normalized = provider.toLowerCase();
    return _providerLabels[normalized] ?? provider;
  }

  static Color tokenUsageRing(double ratio, ColorScheme colorScheme) {
    if (ratio >= 0.90) return colorScheme.error;
    if (ratio >= 0.75) return warningHigh;
    if (ratio >= 0.50) return warning;
    return success;
  }

  static Color planStepDone(ColorScheme colorScheme) {
    return colorScheme.brightness == Brightness.dark
        ? const Color(0xFF81C784)
        : success;
  }
}
