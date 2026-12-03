import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'repositories/catalog_repository.dart';
import 'screens/catalog_detail_screen.dart';
import 'screens/catalog_form_screen.dart';
import 'screens/catalog_list_screen.dart';
import 'state/catalog_provider.dart';
import 'state/form_navigation_guard.dart';

void main() => runApp(
  MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => CatalogProvider()),
      ChangeNotifierProvider(create: (_) => FormNavigationGuard()),
    ],
    child: const MyApp(),
  ),
);

final GoRouter appRouter = GoRouter(
  initialLocation: '/games',
  routes: [
    ShellRoute(
      builder: (context, state, child) => CatalogShell(child: child),
      routes: [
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
  Widget build(BuildContext context) => MaterialApp.router(
    debugShowCheckedModeBanner: false,
    title: 'Каталог компьютерных игр',
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
      useMaterial3: true,
    ),
    routerConfig: appRouter,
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
    final selected = index < 0 ? 0 : index;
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
          body: compact
              ? content
              : Row(
                  children: [
                    NavigationRail(
                      backgroundColor: Colors.deepPurple.shade50,
                      selectedIndex: selected,
                      onDestinationSelected: navigate,
                      labelType: NavigationRailLabelType.all,
                      leading: const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Icon(
                          Icons.sports_esports,
                          size: 36,
                          color: Colors.deepPurple,
                        ),
                      ),
                      destinations: const [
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
                        NavigationRailDestination(
                          icon: Icon(Icons.person_outline),
                          selectedIcon: Icon(Icons.person),
                          label: Text('Игроки'),
                        ),
                      ],
                    ),
                    const VerticalDivider(width: 1),
                    Expanded(child: content),
                  ],
                ),
          bottomNavigationBar: compact
              ? NavigationBar(
                  selectedIndex: selected,
                  onDestinationSelected: navigate,
                  destinations: const [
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
