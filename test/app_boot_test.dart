import 'package:chale_act/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app boots with provider wiring intact', (tester) async {
    await tester.pumpWidget(const ChaleActApp());
    await tester.pump();

    expect(find.text('🎭'), findsOneWidget);
    expect(find.text('Choose Your Vibe'), findsOneWidget);
    expect(find.text('Trotro & Traffic'), findsOneWidget);
    expect(find.text('Play Now'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
  });
}
