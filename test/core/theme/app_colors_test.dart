import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:chat_agent/core/theme/app_colors.dart';

void main() {
  test('provider colors and labels are centralized', () {
    expect(AppColors.provider('deepseek'), const Color(0xFF4A90E2));
    expect(AppColors.provider('OPENAI'), const Color(0xFF10A37F));
    expect(AppColors.provider('unknown'), const Color(0xFF6B7280));

    expect(AppColors.providerLabel('minimax'), 'MiniMax');
    expect(AppColors.providerLabel('custom-provider'), 'custom-provider');
  });

  test('token usage ring uses semantic thresholds', () {
    const colorScheme = ColorScheme.light(error: Color(0xFFBA1A1A));

    expect(AppColors.tokenUsageRing(0.95, colorScheme), colorScheme.error);
    expect(AppColors.tokenUsageRing(0.80, colorScheme), AppColors.warningHigh);
    expect(AppColors.tokenUsageRing(0.60, colorScheme), AppColors.warning);
    expect(AppColors.tokenUsageRing(0.20, colorScheme), AppColors.success);
  });

  test('plan done color adapts to brightness', () {
    expect(
      AppColors.planStepDone(const ColorScheme.light()),
      AppColors.success,
    );
    expect(
      AppColors.planStepDone(const ColorScheme.dark()),
      const Color(0xFF81C784),
    );
  });
}
