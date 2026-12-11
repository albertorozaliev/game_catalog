import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'repositories/catalog_repository.dart';
import 'screens/catalog_detail_screen.dart';
import 'screens/catalog_form_screen.dart';
import 'screens/catalog_list_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/role_screens.dart';
import 'state/catalog_provider.dart';
import 'state/auth_controller.dart';
import 'state/form_navigation_guard.dart';
import 'network/api_client.dart';

final apiClient = ApiClient();
final authController = AuthController(apiClient);
void main() => runApp(
  MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: apiClient),
      ChangeNotifierProvider<AuthController>.value(value: authController),
      ChangeNotifierProvider(create: (_) => CatalogProvider(client: apiClient)),
      ChangeNotifierProvider(create: (_) => FormNavigationGuard()),
    ],
    child: const MyApp(),
  ),
);

final GoRouter appRouter = GoRouter(
  initialLocation: '/games',
  refreshListenable: authController,
  redirect: (context, state) {
    final path = state.uri.path;
    if (!authController.ready) {
      return path == '/loading'
          ? null
          : '/loading?from=${Uri.encodeComponent(state.uri.toString())}';
    }
    if (path == '/loading') {
      final from = state.uri.queryParameters['from'];
      return from != null &&
              from.startsWith('/') &&
              !from.startsWith('//') &&
              !from.startsWith('/loading')
          ? from
          : '/games';
    }
    final public = path == '/login' || path == '/register';
    if (!authController.loggedIn) {
      if (public) return null;
      return '/login?from=${Uri.encodeComponent(state.uri.toString())}';
    }
    if (public) return '/games';
    if (path == '/denied') return null;
    final role = authController.role!;
    if (path == '/work' && role != UserRole.worker) return '/denied';
    if ((path == '/admin' || path == '/stats') && role != UserRole.admin) {
      return '/denied';
    }
    if (path.startsWith('/players') && !can(role, Ability.readPlayers)) {
      return '/denied';
    }
    if (path.endsWith('/new') || path.endsWith('/edit')) {
      if (!can(role, Ability.editCatalog)) return '/denied';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/loading',
      builder: (_, _) =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
    ),
    GoRoute(path: '/login', builder: (_, _) => const AuthScreen()),
    GoRoute(
      path: '/register',
      builder: (_, _) => const AuthScreen(registration: true),
    ),
    GoRoute(path: '/denied', builder: (_, _) => const DeniedScreen()),
    ShellRoute(
      builder: (context, state, child) => CatalogShell(child: child),
      routes: [
        GoRoute(path: '/work', builder: (_, _) => const WorkerScreen()),
        GoRoute(path: '/admin', builder: (_, _) => const AdminScreen()),
        GoRoute(
          path: '/stats',
          builder: (_, _) => const AdminScreen(stats: true),
        ),
        for (final kind in CatalogKind.values) ...[
          GoRoute(
            path: '/${kind.path}',
            builder: (context, state) =>
                CatalogListScreen(key: ValueKey(kind), kind: kind),
          ),
          GoRoute(
            path: '/${kind.path}/new',
            builder: (context, state) => CatalogFormScreen(kind: kind),
          ),
          GoRoute(
            path: '/${kind.path}/:id/edit',
            builder: (context, state) => CatalogFormScreen(
              kind: kind,
              id: int.tryParse(state.pathParameters['id'] ?? ''),
            ),
          ),
          GoRoute(
            path: '/${kind.path}/:id',
            builder: (context, state) => CatalogDetailScreen(
              kind: kind,
              id: int.tryParse(state.pathParameters['id'] ?? '') ?? -1,
            ),
          ),
        ],
      ],
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: (_, _) {
      authController.activity();
      return KeyEventResult.ignored;
    },
    child: Listener(
      onPointerDown: (_) => authController.activity(),
      onPointerMove: (_) => authController.activity(),
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        title: 'Каталог компьютерных игр',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
        ),
        routerConfig: appRouter,
        builder: (context, child) => FocusTraversalGroup(
          policy: WidgetOrderTraversalPolicy(),
          child: Column(
            children: [
              if (context.watch<AuthController>().warning)
                MaterialBanner(
                  content: const Text(
                    'Через 30 секунд сессия завершится из-за неактивности.',
                  ),
                  actions: [
                    TextButton(
                      onPressed: authController.activity,
                      child: const Text('Продолжить'),
                    ),
                  ],
                ),
              Expanded(child: child ?? const SizedBox()),
            ],
          ),
        ),
      ),
    ),
  );
}

class CatalogShell extends StatelessWidget {
  final Widget child;
  const CatalogShell({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatalogProvider>();
    if (!provider.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final path = GoRouterState.of(context).uri.path;
    final index = CatalogKind.values.indexWhere(
      (kind) => path == '/${kind.path}' || path.startsWith('/${kind.path}/'),
    );
    final selected = index < 0 ? null : index;
    final auth = context.watch<AuthController>();
    Future<void> navigate(int next) async {
      if (!await context.read<FormNavigationGuard>().mayNavigate() ||
          !context.mounted) {
        return;
      }
      context.go('/${CatalogKind.values[next].path}');
    }

    final notice = provider.notice;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 760;
        final content = Column(
          children: [
            if (compact && auth.role == UserRole.admin)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => context.go('/admin'),
                        icon: const Icon(Icons.manage_accounts_outlined),
                        label: const Text('Роли'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () => context.go('/stats'),
                        icon: const Icon(Icons.bar_chart),
                        label: const Text('Статистика'),
                      ),
                    ),
                  ],
                ),
              ),
            if (notice != null)
              MaterialBanner(
                content: Text(notice),
                actions: [
                  TextButton(
                    onPressed: provider.dismissNotice,
                    child: const Text('Понятно'),
                  ),
                ],
              ),
            Expanded(child: child),
          ],
        );
        return Scaffold(
          appBar: AppBar(
            title: Text(
              compact ? 'Каталог игр' : 'Каталог — ${auth.name ?? ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (!compact && auth.role == UserRole.worker)
                TextButton(
                  onPressed: () => context.go('/work'),
                  child: const Text('Рабочее место'),
                ),
              if (!compact && auth.role == UserRole.admin) ...[
                TextButton(
                  onPressed: () => context.go('/admin'),
                  child: const Text('Роли'),
                ),
                TextButton(
                  onPressed: () => context.go('/stats'),
                  child: const Text('Статистика'),
                ),
              ],
              if (compact && auth.role != UserRole.user)
                PopupMenuButton<String>(
                  tooltip: 'Разделы управления',
                  onSelected: (route) async {
                    if (await context
                            .read<FormNavigationGuard>()
                            .mayNavigate() &&
                        context.mounted) {
                      context.go(route);
                    }
                  },
                  itemBuilder: (_) => [
                    if (auth.role == UserRole.worker)
                      const PopupMenuItem(
                        value: '/work',
                        child: Text('Рабочее место'),
                      ),
                    if (auth.role == UserRole.admin) ...[
                      const PopupMenuItem(
                        value: '/admin',
                        child: Text('Пользователи и роли'),
                      ),
                      const PopupMenuItem(
                        value: '/stats',
                        child: Text('Статистика'),
                      ),
                    ],
                  ],
                ),
              IconButton(
                tooltip: 'Выйти',
                onPressed: () => auth.logout(),
                icon: const Icon(Icons.logout),
              ),
            ],
          ),
          body: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1520),
              child: compact
                  ? content
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SingleChildScrollView(
                          child: IntrinsicHeight(
                            child: NavigationRail(
                              backgroundColor: Colors.deepPurple.shade50,
                              selectedIndex: selected,
                              onDestinationSelected: navigate,
                              extended: constraints.maxWidth >= 1200,
                              labelType: NavigationRailLabelType.none,
                              leading: const Padding(
                                padding: EdgeInsets.symmetric(vertical: 24),
                                child: Icon(
                                  Icons.sports_esports,
                                  size: 36,
                                  color: Colors.deepPurple,
                                ),
                              ),
                              destinations: [
                                NavigationRailDestination(
                                  icon: Icon(Icons.videogame_asset_outlined),
                                  selectedIcon: Icon(Icons.videogame_asset),
                                  label: Text('Игры'),
                                ),
                                NavigationRailDestination(
                                  icon: Icon(Icons.code_outlined),
                                  selectedIcon: Icon(Icons.code),
                                  label: Text('Разработчики'),
                                ),
                                NavigationRailDestination(
                                  icon: Icon(Icons.category_outlined),
                                  selectedIcon: Icon(Icons.category),
                                  label: Text('Жанры'),
                                ),
                                NavigationRailDestination(
                                  icon: Icon(Icons.business_outlined),
                                  selectedIcon: Icon(Icons.business),
                                  label: Text('Издатели'),
                                ),
                                if (auth.permits(Ability.readPlayers))
                                  NavigationRailDestination(
                                    icon: Icon(Icons.person_outline),
                                    selectedIcon: Icon(Icons.person),
                                    label: Text('Игроки'),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const VerticalDivider(width: 1),
                        Expanded(child: content),
                      ],
                    ),
            ),
          ),
          bottomNavigationBar: compact
              ? NavigationBar(
                  selectedIndex: selected ?? 0,
                  onDestinationSelected: navigate,
                  destinations: [
                    NavigationDestination(
                      icon: Icon(Icons.videogame_asset),
                      label: 'Игры',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.code),
                      label: 'Студии',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.category),
                      label: 'Жанры',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.business),
                      label: 'Издатели',
                    ),
                    if (auth.permits(Ability.readPlayers))
                      NavigationDestination(
                        icon: Icon(Icons.person),
                        label: 'Игроки',
                      ),
                  ],
                )
              : null,
        );
      },
    );
  }
}
