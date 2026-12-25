import 'dart:io';

import 'package:ezbet_elborg_guide/main.dart';
import 'package:ezbet_elborg_guide/models/admin_entry.dart';
import 'package:ezbet_elborg_guide/models/news_item.dart';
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
      expect(find.text('01554440979'), findsOneWidget);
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
      expect(map['sortOrder'], 0);
      expect(map['updatedAt'], '2026-12-23T12:00:00Z');
      expect(map.keys.length, 18);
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

    testWidgets(
      'HomeScreen shows custom categories in the same equal-size grid, supports built-in overrides, and renders ad banner slot',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2600);
        tester.view.devicePixelRatio = 2.625;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({
          'dalilak_categories_v1': '['
              '{"id":"cat-telecom","title":"خدمات الاتصالات والإنترنت","shortTitle":"اتصالات","subtitle":"انترنت","iconKey":"computer","colorHex":"#D97706","active":true,"createdAt":"2026-12-24T00:00:00Z"},'
              '{"id":"builtin-doctors","title":"عيادات وأطباء المدينة","shortTitle":"عيادات","subtitle":"تخصصات","iconKey":"category","colorHex":"#15803D","active":true,"createdAt":"2026-12-24T00:00:00Z"}'
              ']',
        });
        final controller = DirectoryController();
        await controller.init(
          overrideAssetJson:
              File('assets/data/services.json').readAsStringSync(),
        );

        // Built-in override must NOT duplicate inside custom category lists.
        expect(controller.allCustomCategories, hasLength(1));
        expect(controller.allCustomCategories.first.id, 'cat-telecom');
        expect(controller.categoryTitle(ServiceCategory.doctors), 'عيادات وأطباء المدينة');
        expect(controller.categoryShortTitle(ServiceCategory.doctors), 'عيادات');

        await tester.pumpWidget(
          EzbetElBorgApp(controller: controller, tickerAutoScroll: false),
        );
        await tester.pumpAndSettle();

        // Scroll category grid into view (so both built-in renamed tile and custom tile are built).
        await tester.scrollUntilVisible(
          find.text('عيادات'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        final doctorsTile = find.ancestor(
          of: find.text('عيادات'),
          matching: find.byType(Card),
        ).first;
        final scrollState =
            tester.state<ScrollableState>(find.byType(Scrollable).first);
        final doctorsSize = tester.getSize(doctorsTile);
        final doctorsAbsY =
            scrollState.position.pixels + tester.getTopLeft(doctorsTile).dy;

        await tester.scrollUntilVisible(
          find.text('اتصالات'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        final telecomTile = find.ancestor(
          of: find.text('اتصالات'),
          matching: find.byType(Card),
        ).first;
        final telecomSize = tester.getSize(telecomTile);
        final telecomAbsY =
            scrollState.position.pixels + tester.getTopLeft(telecomTile).dy;

        expect(telecomSize.width, closeTo(doctorsSize.width, 0.5));
        expect(telecomSize.height, closeTo(doctorsSize.height, 0.5));
        // Custom category sits automatically after (below) built-in categories.
        expect(telecomAbsY, greaterThan(doctorsAbsY));

        // Reserved ad banner slot displays house self-ad when no sponsor ads exist.
        await tester.scrollUntilVisible(
          find.text('إعلانات وعروض'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('إعلانات وعروض'), findsOneWidget);
        expect(find.text('احجز إعلانك واتساب'), findsOneWidget);
      },
    );

    test('AppDisplaySettings supports live adminPhone and Egyptian WhatsApp normalization', () {
      const defaults = AppDisplaySettings();
      expect(defaults.adminPhone, '01554440979');
      expect(defaults.cleanAdminWhatsApp, '201554440979');

      // Backwards compatibility when older /settings/app doc omits phone fields.
      final legacy = AppDisplaySettings.fromJson({
        'appName': 'دليلك',
        'appSubtitle': 'دمياط',
        'tickerEnabled': true,
      });
      expect(legacy.adminPhone, '01554440979');
      expect(legacy.cleanAdminWhatsApp, '201554440979');

      // Custom local Egyptian number auto-converts to 201... international format.
      final custom = AppDisplaySettings.fromJson({
        'appName': 'دليلك',
        'appSubtitle': 'دمياط',
        'tickerEnabled': true,
        'adminPhone': '01099887766',
        'adminWhatsApp': '01099887766',
      });
      final payload = custom.toFirestoreJson(updatedAtIso: '2026-12-24T12:00:00Z');
      expect(payload['adminPhone'], '01099887766');
      expect(payload['adminWhatsApp'], '201099887766');
      expect(payload.keys.length, 6);
    });

    test('compareServiceItems ranks explicit sortOrder first then featured then name', () {
      const regularA = ServiceItem(
        id: 'a',
        name: 'أمل',
        category: ServiceCategory.doctors,
        subcategory: 'باطنة',
        phone: '01000000001',
        area: 'عزبة البرج',
      );
      const featuredNoOrder = ServiceItem(
        id: 'b',
        name: 'يوسف',
        category: ServiceCategory.doctors,
        subcategory: 'باطنة',
        phone: '01000000002',
        area: 'عزبة البرج',
        featured: true,
      );
      const pinnedSecond = ServiceItem(
        id: 'c',
        name: 'كريم',
        category: ServiceCategory.doctors,
        subcategory: 'باطنة',
        phone: '01000000003',
        area: 'عزبة البرج',
        sortOrder: 2,
      );
      const pinnedFirst = ServiceItem(
        id: 'd',
        name: 'وليد',
        category: ServiceCategory.doctors,
        subcategory: 'باطنة',
        phone: '01000000004',
        area: 'عزبة البرج',
        sortOrder: 1,
      );

      final list = [regularA, featuredNoOrder, pinnedSecond, pinnedFirst]
        ..sort(compareServiceItems);
      expect(list.map((e) => e.id).toList(), ['d', 'c', 'b', 'a']);
    });

    test('AdminEntry normalizes email and matches strict firestore.rules schema', () {
      expect(normalizeAdminEmail('  Dalilak.App@Gmail.com  '), 'dalilak.app@gmail.com');
      expect(isValidAdminEmail('Dalilak.App@Gmail.com'), isTrue);
      expect(isValidAdminEmail('not-an-email'), isFalse);
      expect(isValidAdminEmail(''), isFalse);

      final entry = AdminEntry.fromJson({
        'email': '  Dalilak.App@Gmail.COM ',
        'label': 'إيميل التطبيق',
        'active': true,
        'addedAt': '2026-12-25T23:00:00Z',
      });
      final payload = entry.toFirestoreJson(updatedAtIso: '2026-12-25T23:05:00Z');
      expect(payload['email'], 'dalilak.app@gmail.com');
      expect(payload['label'], 'إيميل التطبيق');
      expect(payload['active'], isTrue);
      expect(payload['addedAt'], '2026-12-25T23:00:00Z');
      expect(payload['updatedAt'], '2026-12-25T23:05:00Z');
      expect(payload.keys.length, 5);
    });
  });
}
