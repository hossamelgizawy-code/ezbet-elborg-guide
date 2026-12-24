import 'dart:io';

import 'package:ezbet_elborg_guide/main.dart';
import 'package:ezbet_elborg_guide/models/service_item.dart';
import 'package:ezbet_elborg_guide/state/directory_controller.dart';
import 'package:ezbet_elborg_guide/widgets/news_ticker_bar.dart';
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

      await tester.pumpWidget(
        EzbetElBorgApp(controller: controller, tickerAutoScroll: false),
      );
      await tester.pumpAndSettle();

      // Home header, emergency SOS, expanded categories, and places banner
      expect(find.text('دليلك'), findsOneWidget);
      expect(find.text('123'), findsWidgets);
      expect(find.text('122'), findsWidgets);
      expect(find.text('180'), findsWidgets);
      expect(controller.allItems.length, greaterThanOrEqualTo(50));
      expect(controller.countForCategory(ServiceCategory.marine), greaterThan(0));
      expect(controller.countForCategory(ServiceCategory.craftsmen), greaterThan(0));
      expect(controller.countForCategory(ServiceCategory.transport), greaterThan(0));
      expect(controller.countForCategory(ServiceCategory.labs), greaterThan(0));
      expect(controller.countForCategory(ServiceCategory.radiology), greaterThan(0));
      expect(controller.countForCategory(ServiceCategory.physio), greaterThan(0));
      expect(controller.countForCategory(ServiceCategory.sports), greaterThan(0));
      expect(
        controller.allItems.any((e) => e.name.contains('جمعية الصيادين')),
        isTrue,
      );

      // Verify empty-phone landmark parses cleanly from CSV
      final placeItems = parseServicesCsv(
        'id,name,category,subcategory,phone,area\n'
        'p1,طابية عرابي,places,معلم أثري,,عزبة البرج',
      );
      expect(placeItems, hasLength(1));
      expect(placeItems.first.hasPhone, isFalse);
      expect(placeItems.first.category, ServiceCategory.places);

      await tester.scrollUntilVisible(
        find.text('أبرز خدمات ومعالم المدينة'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('أبرز خدمات ومعالم المدينة'), findsOneWidget);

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

      // Verify 3-zone counts & separate town filtering (national hotlines remain visible)
      expect(controller.allItems.length, greaterThanOrEqualTo(60));
      expect(controller.countForZone(ServiceZone.rasElBar), greaterThanOrEqualTo(8));
      expect(controller.countForZone(ServiceZone.sheikhDorgham), greaterThanOrEqualTo(2));

      controller.setSearchQuery('');
      controller.setZone(ServiceZone.rasElBar);
      await tester.pumpAndSettle();
      expect(
        controller.filteredItems.any((e) => e.name.contains('اللسان')),
        isTrue,
      );
      expect(
        controller.filteredItems.any((e) => e.zone == ServiceZone.sheikhDorgham),
        isFalse,
      );
      controller.setZone(null);
      await tester.pumpAndSettle();

      // Verify owner-moderated ContactScreen tab renders with live contact info
      await tester.tap(find.text('تواصل'));
      await tester.pumpAndSettle();
      expect(find.text('تواصل واقترح'), findsOneWidget);
      expect(find.text('التواصل المباشر مع الإدارة'), findsOneWidget);
      expect(find.text('01222422455'), findsOneWidget);
      expect(find.text('اتصال'), findsOneWidget);
      expect(find.text('واتساب'), findsOneWidget);
    });

    test('toFirestoreJson matches strict firestore.rules schema', () {
      const item = ServiceItem(
        id: 'doc-1',
        name: 'صيدلية تجريبية',
        category: ServiceCategory.pharmacies,
        subcategory: 'صيدلية',
        zone: ServiceZone.ezbetElBorg,
        phone: '01200000000',
        area: 'شارع الفنار',
        isCustom: true,
        isSynced: true,
      );
      final map = item.toFirestoreJson(updatedAtIso: '2026-12-23T12:00:00Z');
      expect(map.containsKey('isCustom'), isFalse);
      expect(map.containsKey('isSynced'), isFalse);
      expect(map['id'], 'doc-1');
      expect(map['zone'], 'ezbetElBorg');
      expect(map['category'], 'pharmacies');
      expect(map['customCategoryId'], '');
      expect(map['mapUrl'], '');
      expect(map['imageUrl'], '');
      expect(map['updatedAt'], '2026-12-23T12:00:00Z');
      expect(map.keys.length, 17);
    });

    testWidgets(
      'NewsTickerBar scrolls continuously left-to-right in RTL and pauses on touch',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final controller = DirectoryController();
        await controller.init(
          overrideAssetJson:
              File('assets/data/services.json').readAsStringSync(),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: const SizedBox.expand(),
                bottomNavigationBar: NewsTickerBar(
                  controller: controller,
                  autoScroll: true,
                ),
              ),
            ),
          ),
        );

        // Initial layout frame measures loop width and arms ticker elapsed time.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        final scrollableFinder = find.descendant(
          of: find.byType(NewsTickerBar),
          matching: find.byType(Scrollable),
        );
        expect(scrollableFinder, findsOneWidget);

        final textFinder = find.textContaining('أهلاً بكم في تطبيق دليلك');
        expect(textFinder, findsWidgets);
        final firstText = tester.widget<Text>(textFinder.first);
        expect(firstText.softWrap, isFalse);

        // Pump several realistic animation frames (each <= 0.25s).
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }

        final position =
            tester.state<ScrollableState>(scrollableFinder).position;
        final offsetAfterScroll = position.pixels;
        expect(offsetAfterScroll, greaterThan(0.0));

        // Holding down on the ticker pauses automatic movement.
        final gesture = await tester.startGesture(
          tester.getCenter(find.byType(NewsTickerBar)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(position.pixels, equals(offsetAfterScroll));

        // Releasing resumes smooth scrolling.
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 100));
        expect(position.pixels, greaterThan(offsetAfterScroll));
      },
    );
  });
}
