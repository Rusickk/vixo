import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vixo/app/vixo_app.dart';
import 'package:vixo/features/shell/presentation/widgets/desktop_sidebar.dart';

void main() {
  testWidgets(
    'Vixo desktop shell keeps sidebar on sub-pages with clean active state',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const VixoApp());
      await tester.pumpAndSettle();

      expect(find.text('Главная'), findsAtLeastNWidgets(1));
      expect(find.text('Каталог'), findsOneWidget);
      expect(find.text('Библиотека'), findsOneWidget);
      expect(find.text('Ещё'), findsOneWidget);
      expect(find.text('Профиль'), findsOneWidget);
      expect(
        tester.widget<DesktopSidebar>(find.byType(DesktopSidebar)).currentIndex,
        0,
      );

      // Switch to Catalog tab
      await tester.tap(find.text('Каталог'));
      await tester.pumpAndSettle();
      expect(find.text('Каталог'), findsNWidgets(2));
      expect(
        tester.widget<DesktopSidebar>(find.byType(DesktopSidebar)).currentIndex,
        1,
      );

      // Open "Ещё" -> "Настройки": sidebar stays visible, no tab highlighted (-1)
      await tester.tap(find.text('Ещё'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Настройки'));
      await tester.pumpAndSettle();

      expect(find.byType(DesktopSidebar), findsOneWidget);
      expect(
        tester.widget<DesktopSidebar>(find.byType(DesktopSidebar)).currentIndex,
        -1,
      );

      // Click Catalog directly from Settings -> returns cleanly with index 1
      await tester.tap(find.text('Каталог'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<DesktopSidebar>(find.byType(DesktopSidebar)).currentIndex,
        1,
      );
    },
  );
}
