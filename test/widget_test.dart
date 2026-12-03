import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:transgaz/app/app.dart';

void main() {
  testWidgets('la pornire se afiseaza alegerea rolului', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: TransgazApp()));

    expect(find.text('Urmărire PIG'), findsOneWidget);
    expect(find.text('Vizitator'), findsOneWidget);
    expect(find.text('Inginer'), findsOneWidget);
    expect(find.text('Admin'), findsOneWidget);
  });
}
