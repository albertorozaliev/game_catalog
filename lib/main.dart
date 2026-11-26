
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import 'state/game_provider.dart';
import 'state/developer_provider.dart';

import 'screens/games_screen.dart';
import 'screens/developers_screen.dart';
import 'screens/game_details_screen.dart';
import 'screens/developer_details_screen.dart';

import 'widgets/game_url_sync.dart';

void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => GameProvider(),
        ),
        ChangeNotifierProvider(
          create: (_) => DeveloperProvider(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

final GoRouter appRouter = GoRouter(
  initialLocation: '/games',
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        return MainLayout(child: child);
      },
      routes: [
        GoRoute(
          path: '/games',
          builder: (context, state) {
            return GameUrlSync(
              child: const GamesScreen(),
            );
          },
        ),
        GoRoute(
          path: '/games/:id',
          builder: (context, state) {
            final id = int.parse(
              state.pathParameters['id']!,
            );

            return GameDetailsScreen(gameId: id);
          },
        ),
        GoRoute(
          path: '/developers',
          builder: (context, state) {
            return const DevelopersScreen();
          },
        ),
        GoRoute(
          path: '/developers/:id',
          builder: (context, state) {
            final id = int.parse(
              state.pathParameters['id']!,
            );

            return DeveloperDetailsScreen(
              developerId: id,
            );
          },
        ),
      ],
    ),
  ],
);

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      title: 'Game Catalog',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
        ),
        useMaterial3: true,
      ),
      routerConfig: appRouter,
    );
  }
}

class MainLayout extends StatelessWidget {
  final Widget child;

  const MainLayout({
    super.key,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final currentLocation =
        GoRouterState.of(context).uri.path;

    final selectedIndex =
        currentLocation.startsWith('/developers') ? 1 : 0;

    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            backgroundColor: Colors.deepPurple.shade50,
            selectedIndex: selectedIndex,
            onDestinationSelected: (index) {
              if (index == 0) {
                context.go('/games');
              } else {
                context.go('/developers');
              }
            },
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
                icon: Icon(Icons.business_outlined),
                selectedIcon: Icon(Icons.business),
                label: Text('Разработчики'),
              ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: child),
        ],
      ),
    );
  }
}
