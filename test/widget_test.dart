import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_music_dj/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MusicDJApp());
    expect(find.text('Good Morning'), findsWidgets);
  });
}
