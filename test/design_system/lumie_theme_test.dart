import 'package:ai_story_pet/design_system/lumie_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('night theme maps the approved semantic colors', () {
    final theme = LumieTheme.night;

    expect(theme.scaffoldBackgroundColor, LumieColors.night);
    expect(theme.colorScheme.surface, LumieColors.surface);
    expect(theme.colorScheme.primary, LumieColors.starlight);
    expect(theme.colorScheme.secondary, LumieColors.lavender);
    expect(theme.colorScheme.tertiaryContainer, LumieColors.softMint);
  });

  test('night theme maps the approved typography', () {
    final text = LumieTheme.night.textTheme;

    expect(text.displayLarge?.fontFamily, LumieTypography.displayFamily);
    expect(text.displayLarge?.fontSize, 32);
    expect(text.displayLarge?.height, 38 / 32);
    expect(text.titleLarge?.fontSize, 24);
    expect(text.bodyLarge?.fontFamily, LumieTypography.bodyFamily);
    expect(text.bodyLarge?.fontSize, 16);
    expect(text.labelLarge?.fontWeight, FontWeight.w600);
  });

  testWidgets('shared card exposes selected semantics', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: LumieTheme.night,
        home: const Scaffold(
          body: LumieCard(selected: true, child: Text('Selected story')),
        ),
      ),
    );

    final semantics = tester.getSemantics(find.byType(LumieCard));
    expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
  });
}
