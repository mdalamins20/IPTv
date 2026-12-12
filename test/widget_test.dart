import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iptv/app.dart';

void main() {
  testWidgets('IptvApp renders root scaffold', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: IptvApp()));
    expect(find.text('iptv'), findsOneWidget);
  });
}
