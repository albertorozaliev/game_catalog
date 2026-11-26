
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/developer_provider.dart';
import '../state/game_provider.dart';

class DeveloperDetailsScreen extends StatelessWidget {
  final int developerId;

  const DeveloperDetailsScreen({
    super.key,
    required this.developerId,
  });

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeveloperProvider>();
    final gameProvider = context.watch<GameProvider>();

    final developer = provider.getById(developerId);

    if (developer == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Разработчик')),
        body: const Center(
          child: Text('Разработчик не найден'),
        ),
      );
    }

    final games = gameProvider.allGames
        .where((game) => game.developerId == developer.id)
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация о разработчике'),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        developer.name,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const Divider(height: 32),
                      _info('Страна', developer.country),
                      _info(
                        'Год основания',
                        developer.foundedYear.toString(),
                      ),
                      _info('Сайт', developer.website),
                      _info('Количество игр', games.length.toString()),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Игры разработчика',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              if (games.isEmpty)
                const Text('Игры не найдены')
              else
                ...games.map(
                  (game) => Card(
                    child: ListTile(
                      title: Text(game.title),
                      subtitle: Text(
                        '${game.genre} • ${game.releaseYear}',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _info(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 150,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
