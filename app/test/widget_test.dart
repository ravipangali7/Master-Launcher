import 'package:flutter_test/flutter_test.dart';
import 'package:masterlauncher/main.dart';

void main() {
  testWidgets('Master Launcher loads', (WidgetTester tester) async {
    await tester.pumpWidget(const MasterLauncherApp());
    expect(find.text('Master Launcher'), findsOneWidget);
  });
}
