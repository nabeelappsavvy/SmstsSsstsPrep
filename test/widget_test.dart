import 'package:flutter_test/flutter_test.dart';
import 'package:smsts_sssts/main.dart';
void main() { testWidgets('home shows tracks', (t) async {
  await t.pumpWidget(const App()); await t.pump();
  expect(find.text('SMSTS + SSSTS Test Prep'), findsOneWidget);
});}
