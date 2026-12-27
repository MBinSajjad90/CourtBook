import 'package:flutter_test/flutter_test.dart';
import 'package:court_book_app/app.dart';

void main() {
  testWidgets('CourtBook splash renders brand and tagline', (tester) async {
    await tester.pumpWidget(const CourtBookApp());
    expect(find.text('CourtBook'), findsOneWidget);
    expect(find.text('Find your court, Book your game'), findsOneWidget);
  });
}
