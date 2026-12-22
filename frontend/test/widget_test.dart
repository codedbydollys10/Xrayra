import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:xrayra/main.dart';
import 'package:xrayra/theme/app_colors.dart';

void main() {
  testWidgets('Xrayra opens the sign-in screen', (tester) async {
    await tester.pumpWidget(const ChestXApp());
    await tester.pumpAndSettle();

    expect(find.text('Xrayra'), findsOneWidget);
    final theme = Theme.of(tester.element(find.text('Xrayra')));
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, AppColors.sage);
    expect(theme.scaffoldBackgroundColor, AppColors.background);
  });
}
