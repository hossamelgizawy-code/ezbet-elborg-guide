import 'dart:io';

import 'package:ezbet_elborg_guide/main.dart';
import 'package:ezbet_elborg_guide/models/service_item.dart';
import 'package:ezbet_elborg_guide/state/directory_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Arabic search & CSV parser', () {
    test('normalizeArabic unifies hamza, ta marbuta, and alif maqsura', () {
      expect(normalizeArabic('الإسْعافْ'), equals('الاسعاف'));
      expect(normalizeArabic('مكتبة عزبة البرج'), equals('مكتبه عزبه البرج'));
      expect(normalizeArabic('مستشفى'), equals('مستشفي'));
    });

    test('parseServicesCsv handles quoted Arabic cells and flags', () {
      const csv = '\uFEFF'
          'id,name,category,subcategory,phone,whatsapp,area,hours,is24h,verified,featured,notes\n'
          't1,"صيدلية الأمل, فرع الفنار",doctors,صيدلية,01012345678,01012345678,"شارع الفنار, عزبة البرج",24 ساعة,true,true,false,"توصيل داخل المدينة"';
      final items = parseServicesCsv(csv);
      expect(items, hasLength(1));
      expect(items.first.name, 'صيدلية الأمل, فرع الفنار');
      expect(items.first.category, ServiceCategory.doctors);
      expect(items.first.is24h, isTrue);
      expect(items.first.verified, isTrue);
      expect(items.first.cleanWhatsapp, '201012345678');
    });
  });

  group('DirectoryController & UI smoke tests', () {
    testWidgets('renders Ezbet El-Borg home, emergency SOS, and search filter', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final jsonRaw =
          File('assets/data/services.json').readAsStringSync();
      final controller = DirectoryController();
      await controller.init(overrideAssetJson: jsonRaw);

      await tester.pumpWidget(EzbetElBorgApp(controller: controller));
      await tester.pumpAndSettle();

      // Home header and real Egyptian emergency hotlines
      expect(find.text('دليل عزبة البرج'), findsOneWidget);
      expect(find.text('123'), findsWidgets);
      expect(find.text('122'), findsWidgets);
      expect(find.text('180'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('أبرز خدمات عزبة البرج'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('أبرز خدمات عزبة البرج'), findsOneWidget);

      // Open directory via navigation bar
      await tester.tap(find.text('الدليل'));
      await tester.pumpAndSettle();
      expect(find.text('دليل الخدمات'), findsOneWidget);

      // Search with forgiving Arabic normalization ("الاسعاف" without hamza)
      controller.setSearchQuery('الاسعاف');
      await tester.pumpAndSettle();
      expect(controller.filteredItems.any((e) => e.phone == '123'), isTrue);

      // Favorites toggle
      final beforeFav = controller.isFavorite('res-ayoub');
      await controller.toggleFavorite('res-ayoub');
      expect(controller.isFavorite('res-ayoub'), isNot(beforeFav));
    });
  });
}
