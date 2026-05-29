import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:livingstone_museum/app.dart';
import 'package:livingstone_museum/ui/first_run/first_run_screen.dart';
import 'package:livingstone_museum/ui/section_home/section_home_screen.dart';
import 'package:livingstone_museum/ui/sub_topic/sub_topic_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'full visitor flow: first-run -> section -> sub-topic -> swipe -> back',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const ProviderScope(child: LivingstoneMuseumApp()));
    await tester.pumpAndSettle();
    expect(find.byType(FirstRunScreen), findsOneWidget);

    await tester.tap(find.text('Entomology'));
    await tester.pumpAndSettle();
    expect(find.byType(SectionHomeScreen), findsOneWidget);
    expect(find.textContaining('Insects of southern Africa'), findsOneWidget);

    // Tap sub_beetles card
    await tester.tap(find.text('Beetles'));
    await tester.pumpAndSettle();
    expect(find.byType(SubTopicScreen), findsOneWidget);
    expect(find.text('The Jewel Beetle'), findsOneWidget);

    // Swipe to next slide
    await tester.drag(
      find.text(
        'Family Buprestidae — brilliantly iridescent beetles that bore into wood as larvae.',
      ),
      const Offset(-400, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dung Beetles'), findsOneWidget);

    // Back to section home
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(SectionHomeScreen), findsOneWidget);
  });
}
