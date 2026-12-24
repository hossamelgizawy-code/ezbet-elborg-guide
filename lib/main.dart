import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';

import 'firebase_options.dart';
import 'models/service_item.dart';
import 'screens/contact_screen.dart';
import 'screens/directory_screen.dart';
import 'screens/favorites_screen.dart';
import 'screens/home_screen.dart';
import 'services/cloud_directory_service.dart';
import 'state/directory_controller.dart';
import 'theme/app_theme.dart';
import 'widgets/lighthouse_watermark.dart';
import 'widgets/news_ticker_bar.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  CloudDirectoryBackend? cloudBackend;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    cloudBackend = FirebaseCloudDirectoryBackend();
  } catch (e) {
    debugPrint('Firebase init skipped (offline fallback active): $e');
  }
  final controller = DirectoryController(cloudBackend: cloudBackend);
  runApp(EzbetElBorgApp(controller: controller));
}

class EzbetElBorgApp extends StatefulWidget {
  const EzbetElBorgApp({
    super.key,
    this.controller,
    this.tickerAutoScroll = true,
  });

  final DirectoryController? controller;
  final bool tickerAutoScroll;

  @override
  State<EzbetElBorgApp> createState() => _EzbetElBorgAppState();
}

class _EzbetElBorgAppState extends State<EzbetElBorgApp> {
  late final DirectoryController _controller;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? DirectoryController();
    if (!_controller.isLoaded) {
      _controller.init();
    }
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller,
      builder: (context, _) {
        return MaterialApp(
          title: _controller.appName,
          debugShowCheckedModeBanner: false,
          locale: const Locale('ar', 'EG'),
          supportedLocales: const [Locale('ar', 'EG'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: _controller.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          home: MainShell(
            controller: _controller,
            tickerAutoScroll: widget.tickerAutoScroll,
          ),
        );
      },
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.controller,
    this.tickerAutoScroll = true,
  });

  final DirectoryController controller;
  final bool tickerAutoScroll;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;
  final _focusSearchNotifier = ValueNotifier<int>(0);

  @override
  void dispose() {
    _focusSearchNotifier.dispose();
    super.dispose();
  }

  void _openCategory(ServiceCategory? category) {
    widget.controller.setCategory(category);
    setState(() => _currentIndex = 1);
  }

  void _openCustomCategory(String customCategoryId) {
    widget.controller.setCustomCategory(customCategoryId);
    setState(() => _currentIndex = 1);
  }

  void _openSearch() {
    widget.controller.setCategory(null);
    setState(() => _currentIndex = 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _focusSearchNotifier.value++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    if (!c.isLoaded) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final favCount = c.favoriteIds.length;
    return Scaffold(
      body: Stack(
        children: [
          PositionedDirectional(
            end: -34,
            bottom: -24,
            child: LighthouseWatermark(
              size: 260,
              color: isDark ? const Color(0xFF5CC4FF) : scheme.primary,
              opacity: isDark ? 0.055 : 0.045,
              showLightBeams: true,
            ),
          ),
          IndexedStack(
            index: _currentIndex,
            children: [
              HomeScreen(
                controller: c,
                onOpenCategory: _openCategory,
                onOpenCustomCategory: _openCustomCategory,
                onOpenSearch: _openSearch,
              ),
              DirectoryScreen(
                controller: c,
                focusSearchNotifier: _focusSearchNotifier,
              ),
              FavoritesScreen(controller: c),
              ContactScreen(controller: c),
            ],
          ),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          NewsTickerBar(
            controller: c,
            autoScroll: widget.tickerAutoScroll,
          ),
          NavigationBar(
            selectedIndex: _currentIndex,
            onDestinationSelected: (idx) =>
                setState(() => _currentIndex = idx),
            destinations: [
              const NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'الرئيسية',
              ),
              const NavigationDestination(
                icon: Icon(Icons.list_alt_outlined),
                selectedIcon: Icon(Icons.list_alt_rounded),
                label: 'الدليل',
              ),
              NavigationDestination(
                icon: Badge(
                  isLabelVisible: favCount > 0,
                  label: Text('$favCount'),
                  child: const Icon(Icons.star_outline_rounded),
                ),
                selectedIcon: Badge(
                  isLabelVisible: favCount > 0,
                  label: Text('$favCount'),
                  child: const Icon(Icons.star_rounded),
                ),
                label: 'المفضلة',
              ),
              const NavigationDestination(
                icon: Icon(Icons.support_agent_outlined),
                selectedIcon: Icon(Icons.support_agent_rounded),
                label: 'تواصل',
              ),
            ],
          ),
        ],
      ),
    );
  }
}
