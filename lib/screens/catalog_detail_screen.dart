import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/developer.dart';
import '../models/game.dart';
import '../models/genre.dart';
import '../models/player.dart';
import '../models/publisher.dart';
import '../repositories/catalog_repository.dart';
import '../state/catalog_provider.dart';
import '../widgets/catalog_dialogs.dart';

class CatalogDetailScreen extends StatelessWidget {
  final CatalogKind kind;
  final int id;
  const CatalogDetailScreen({super.key, required this.kind, required this.id});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatalogProvider>();
    final record = provider.byId(kind, id);
    if (record == null) {
      return Scaffold(
        appBar: AppBar(title: Text(kind.singular)),
        body: const Center(child: Text('Запись не найдена')),
      );
    }
    final details = _details(record, provider);
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'К списку',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/${kind.path}'),
        ),
        title: Text(recordTitle(record)),
        actions: [
          IconButton(
            tooltip: 'Изменить',
            icon: const Icon(Icons.edit),
            onPressed: () => context.go('/${kind.path}/$id/edit'),
          ),
          IconButton(
            tooltip: 'Удалить',
            icon: const Icon(Icons.delete_outline),
            onPressed: () async {
              final message = await provider.delete(kind, id);
              if (!context.mounted) return;
              if (message != null) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text(message)));
              } else {
                context.go('/${kind.path}');
              }
            },
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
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
                        recordTitle(record),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const Divider(height: 32),
                      for (final entry in details.entries)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            entry.key,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            entry.value.isEmpty ? '—' : entry.value,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              if (recordDeletedAt(record) != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    final message = await provider.restore(kind, id);
                    if (context.mounted && message != null) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(message)));
                    }
                  },
                  icon: const Icon(Icons.restore),
                  label: const Text('Восстановить'),
                ),
                OutlinedButton(
                  onPressed: () async {
                    if (!await confirmPermanentDelete(
                      context,
                      recordTitle(record),
                    )) {
                      return;
                    }
                    final message = await provider.delete(
                      kind,
                      id,
                      permanent: true,
                    );
                    if (!context.mounted) return;
                    if (message != null) {
                      ScaffoldMessenger.of(
                        context,
                      ).showSnackBar(SnackBar(content: Text(message)));
                    } else {
                      context.go('/${kind.path}');
                    }
                  },
                  child: const Text('Удалить навсегда'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Map<String, String> _details(Object record, CatalogProvider provider) =>
      switch (record) {
        Game game => {
          'Артикул': game.sku,
          'Описание': game.description,
          'Жанры': game.genreIds
              .map((id) => provider.genres.getById(id)?.name ?? '—')
              .join(', '),
          'Платформа': game.platform,
          'Год выпуска': '${game.releaseYear}',
          'Издатель':
              provider.publishers.getById(game.publisherId)?.name ?? '—',
          'Разработчики': game.developerIds
              .map((id) => provider.developers.getById(id)?.name ?? '—')
              .join(', '),
          'Цена': '${game.price.toStringAsFixed(2)} ₽',
          'Рейтинг': '${game.rating}/10',
          'Возрастное ограничение': '${game.ageRating}+',
          'Всего копий': '${game.copiesTotal}',
          'Доступно копий': '${game.copiesAvailable}',
          'Изображение': game.imageUrl,
        },
        Developer developer => {
          'Страна': developer.country,
          'Год основания': '${developer.foundedYear}',
          'Описание': developer.description,
          'Сайт': developer.website,
          'Игры студии': provider.games
              .getAll()
              .where((game) => game.developerIds.contains(developer.id))
              .map((game) => game.title)
              .join(', '),
        },
        Genre genre => {
          'Описание': genre.description,
          'Игры жанра': provider.games
              .getAll()
              .where((game) => game.genreIds.contains(genre.id))
              .map((game) => game.title)
              .join(', '),
        },
        Publisher publisher => {
          'Страна': publisher.country,
          'Год основания': '${publisher.foundedYear}',
          'Почта': publisher.email,
          'Сайт': publisher.website,
          'Студии-партнёры': publisher.developerIds
              .map((id) => provider.developers.getById(id)?.name ?? '—')
              .join(', '),
          'Игры издателя': provider.games
              .getAll()
              .where((game) => game.publisherId == publisher.id)
              .map((game) => game.title)
              .join(', '),
        },
        Player player => {
          'Никнейм': player.username,
          'Почта': player.email,
          'Страна': player.profile.country,
          'Любимая платформа': player.profile.favoritePlatform,
          'Дата регистрации': player.profile.registrationDate
              .toIso8601String()
              .substring(0, 10),
          'О себе': player.profile.bio,
        },
        _ => {},
      };
}
