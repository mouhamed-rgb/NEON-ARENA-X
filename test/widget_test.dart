import 'package:flutter_test/flutter_test.dart';
import 'package:neon_arena_x/energy_rifle.dart';
import 'package:neon_arena_x/main.dart';

void main() {
  testWidgets('home shows rifle and play button', (tester) async {
    await tester.pumpWidget(const NeonApp());
    expect(find.byType(EnergyRifle), findsOneWidget);
    expect(find.text('PLAY'), findsOneWidget);
  });
}
