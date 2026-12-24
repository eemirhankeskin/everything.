import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../design/components.dart';
import '../design/theme.dart';
import '../design/tokens.dart';
import '../features/finance/finance_screen.dart';
import '../features/home/home_screen.dart';
import '../features/insights/insights_screen.dart';
import '../features/plan/plan_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/projects/projects_screen.dart';
import '../features/workspace/workspace_screen.dart';
import 'providers.dart';
import 'shell.dart';

final _rootKey = GlobalKey<NavigatorState>(debugLabel: 'root');

GoRouter buildRouter() {
  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/home',
    routes: [
      // 5 alt sekme: Ana · Takvim · Alan (modüller) · Analiz · Profil
      // Finans ve Projeler "Alan" sekmesinin alt sayfalarıdır; alt bar görünür kalır.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/plan', builder: (_, _) => const PlanScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/workspace',
                builder: (_, _) => const WorkspaceScreen(),
              ),
              GoRoute(
                path: '/finance',
                builder: (_, _) => const FinanceScreen(),
              ),
              GoRoute(
                path: '/projects',
                builder: (_, _) => const ProjectsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/insights',
                builder: (_, _) => const InsightsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

final routerProvider = Provider<GoRouter>((ref) => buildRouter());

class EverythingApp extends ConsumerStatefulWidget {
  const EverythingApp({super.key});

  @override
  ConsumerState<EverythingApp> createState() => _EverythingAppState();
}

class _EverythingAppState extends ConsumerState<EverythingApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(themeModeProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final mode = ref.watch(themeModeProvider);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'everything.',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      themeMode: mode,
      theme: buildTheme(AppPalette.light, Brightness.light),
      darkTheme: buildTheme(AppPalette.dark, Brightness.dark),
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      builder: (context, child) => _AppChrome(
        child: AppBackground(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}

/// Durum çubuğu ikonlarını temaya göre açar/koyulaştırır; web önizlemesinde
/// `?safe=47,34` sorgu parametresi iPhone çentik/ev göstergesi güvenli
/// alanlarını taklit eder (gerçek cihazda değerler iOS'tan gelir).
class _AppChrome extends StatelessWidget {
  const _AppChrome({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    Widget content = child;

    if (kIsWeb) {
      final raw = Uri.base.queryParameters['safe'];
      if (raw != null) {
        final parts = raw.split(',');
        final top = double.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 0;
        final bottom = double.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
        if (top > 0 || bottom > 0) {
          final mq = MediaQuery.of(context);
          content = MediaQuery(
            data: mq.copyWith(
              padding: mq.padding.copyWith(
                top: mq.padding.top + top,
                bottom: mq.padding.bottom + bottom,
              ),
              viewPadding: mq.viewPadding.copyWith(
                top: mq.viewPadding.top + top,
                bottom: mq.viewPadding.bottom + bottom,
              ),
            ),
            child: child,
          );
        }
      }
    }

    final overlay = dark
        ? SystemUiOverlayStyle.light.copyWith(
            statusBarBrightness: Brightness.dark,
          )
        : SystemUiOverlayStyle.dark.copyWith(
            statusBarBrightness: Brightness.light,
          );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlay,
      child: content,
    );
  }
}
