// A deep brand colour disappears on the dark theme's black. Runs for whichever
// brand the tests are built with.
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_pecha/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  test('the brand colours can be seen on the dark theme', () {
    for (final color in [
      AppColors.darkPrimary,
      AppColors.darkAccent,
      AppColors.primaryLight,
    ]) {
      expect(
        _contrast(color, AppColors.backgroundDark),
        greaterThanOrEqualTo(3),
        reason: '$color on the dark background',
      );
    }
  });

  test('white text can be read on the dark theme\'s buttons', () {
    expect(
      _contrast(AppColors.onPrimary, AppColors.darkPrimary),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('white text can be read on the My practices card', () {
    expect(
      _contrast(Colors.white, AppColors.myPracticesBackground),
      greaterThanOrEqualTo(4.5),
    );
  });

  test('the action colour can be seen on black and white', () {
    for (final background in [AppColors.backgroundDark, Colors.white]) {
      expect(
        _contrast(AppColors.brandblue, background),
        greaterThanOrEqualTo(3),
        reason: 'on $background',
      );
    }
  });
}
