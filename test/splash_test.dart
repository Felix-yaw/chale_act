import 'package:chale_act/main.dart';
import 'package:chale_act/views/intro/intro_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('intro shows on cold start then hands over to home', (
    tester,
  ) async {
    await tester.pumpWidget(const ChaleActApp());
    await tester.pump();

    expect(find.byKey(IntroScreen.screenKey), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2100));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(IntroScreen.screenKey), findsNothing);
    expect(find.text('Choose Your Vibe'), findsOneWidget);
  });

  testWidgets('tapping anywhere skips the intro', (tester) async {
    await tester.pumpWidget(const ChaleActApp());
    // Let the intro's enter fade finish before tapping it.
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(IntroScreen.screenKey), findsOneWidget);

    await tester.tap(find.byKey(IntroScreen.screenKey));
    // First pump builds the swap frame (the exit fade starts there), the
    // second drains the 340 ms fade.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(IntroScreen.screenKey), findsNothing);
    expect(find.text('Choose Your Vibe'), findsOneWidget);
  });

  testWidgets('tests can boot straight to the home shell', (tester) async {
    await tester.pumpWidget(const ChaleActApp(showIntro: false));
    await tester.pump();

    expect(find.byKey(IntroScreen.screenKey), findsNothing);
    expect(find.text('Choose Your Vibe'), findsOneWidget);
  });
}
