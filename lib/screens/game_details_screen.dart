
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/game_provider.dart';
import '../state/developer_provider.dart';

class GameDetailsScreen extends StatelessWidget {
  final int gameId;

  const GameDetailsScreen({
    super.key,
    required this.gameId,
  });

  @override
  Widget build(BuildContext context) {
    final gameProvider = context.watch<GameProvider>();
    final developerProvider = context.watch<DeveloperProvider>();

    final game = gameProvider.getById(gameId);

    if (game == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Игра')),
        body: const Center(
          child: Text('Игра не найдена'),
        ),
      );
    }

    final developer = developerProvider.getById(game.developerId);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Информация об игре'),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete),
            onPressed: () {
              gameProvider.deleteGame(game.id);
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Card(
            margin: const EdgeInsets.all(20),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    game.title,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const Divider(height: 32),
                  _info('Жанр', game.genre),
                  _info('Платформа', game.platform),
                  _info('Год выпуска', '${game.releaseYear}'),
                  _info(
                    'Разработчик',
                    developer?.name ?? 'Неизвестен',
                  ),
                  _info('Цена', '\$${game.price}'),
                  _info('Рейтинг', '${game.rating}/10'),
                ],
              ),
            ),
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
