import 'package:flutter_test/flutter_test.dart';

import 'package:revibe/main.dart';
import 'package:revibe/web_main.dart' show ReVibeWebsite;

void main() {
  testWidgets('ReVibe website shows its account actions', (tester) async {
    await tester.pumpWidget(const RevibeApp(home: ReVibeWebsite()));

    expect(find.text('Cleaner streets.\nSmarter pickups.'), findsOneWidget);
    expect(find.text('Create an account'), findsOneWidget);
    expect(find.text('Sign in'), findsWidgets);
  });
}
