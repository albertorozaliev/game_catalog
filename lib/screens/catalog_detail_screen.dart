import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/developer.dart';
import '../models/game.dart';
import '../models/genre.dart';
import '../models/player.dart';
import '../models/publisher.dart';
import '../network/app_exception.dart';
import '../network/request_handle.dart';
import '../repositories/catalog_repository.dart';
import '../state/catalog_provider.dart';
import '../state/auth_controller.dart';
import '../widgets/catalog_dialogs.dart';

class CatalogDetailScreen extends StatefulWidget {
  final CatalogKind kind;
  final String id;
  const CatalogDetailScreen({super.key, required this.kind, required this.id});
  @override
  State<CatalogDetailScreen> createState() => _CatalogDetailScreenState();
}

class _CatalogDetailScreenState extends State<CatalogDetailScreen> {
  Object? record;
  String relatedGames = '';
  AppException? error;
  bool loading = true;
  bool mutating = false;
  RequestHandle? pending;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _load();
    });
  }

  @override
  void dispose() {
    pending?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    pending?.cancel();
    final handle = RequestHandle();
    pending = handle;
    setState(() {
      loading = true;
      error = null;
    });
    final provider = context.read<CatalogProvider>();
    try {
      await provider.loadReferences();
      final item = await provider.fetchOne(
        widget.kind,
        widget.id,
        handle: handle,
      );
      var gamesSummary = '';
      final relation = switch (widget.kind) {
        CatalogKind.developers => 'developerId',
        CatalogKind.genres => 'genreId',
        CatalogKind.publishers => 'publisherId',
        _ => null,
      };
      if (relation != null) {
        final games = await provider.fetchPage(CatalogKind.games, {
          relation: widget.id,
          'page': 0,
          'pageSize': 50,
          'sort': 'title',
        }, handle: handle);
        gamesSummary = games.content
            .map((game) => (game as Game).title)
            .join(', ');
        if (games.totalElements > games.content.length) {
          gamesSummary +=
              ' и ещё ${games.totalElements - games.content.length}';
        }
      }
      if (mounted && !handle.isCancelled) {
        setState(() {
          record = item;
          relatedGames = gamesSummary;
          loading = false;
        });
      }
    } on RequestCancelledException {
      // Screen was closed or a newer request was started.
    } on AppException catch (failure) {
      if (mounted && !handle.isCancelled) {
        setState(() {
          error = failure;
          loading = false;
        });
      }
    }
  }

  Future<void> _mutate(
    Future<void> Function() action, {
    bool leave = false,
  }) async {
    if (mutating) return;
    setState(() => mutating = true);
    try {
      await action();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Операция выполнена на сервере')),
      );
      if (leave) {
        context.go('/${widget.kind.path}');
      } else {
        await _load();
      }
    } on ConflictException catch (failure) {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text('Конфликт данных'),
            content: Text(failure.message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: const Text('Понятно'),
              ),
            ],
          ),
        );
      }
    } on AppException catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    } finally {
      if (mounted) setState(() => mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatalogProvider>();
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'К списку',
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/${widget.kind.path}'),
        ),
        title: Text(
          record == null ? widget.kind.singular : recordTitle(record!),
        ),
        actions: record == null
            ? []
            : [
                if (context.watch<AuthController>().permits(
                  Ability.editCatalog,
                ))
                  IconButton(
                    tooltip: 'Изменить',
                    icon: const Icon(Icons.edit),
                    onPressed: mutating
                        ? null
                        : () => context.go(
                            '/${widget.kind.path}/${widget.id}/edit',
                          ),
                  ),
                if (context.watch<AuthController>().permits(Ability.softDelete))
                  IconButton(
                    tooltip: 'Удалить',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: mutating
                        ? null
                        : () => _mutate(
                            () => provider.delete(widget.kind, widget.id),
                            leave: true,
                          ),
                  ),
              ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : error != null
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error!.message),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            )
          : record == null
          ? const Center(child: Text('Запись не найдена'))
          : Center(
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
                              recordTitle(record!),
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                            const Divider(height: 32),
                            for (final entry in _details(
                              record!,
                              provider,
                            ).entries)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  entry.key,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(
                                  entry.value.isEmpty ? '—' : entry.value,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (record is Game &&
                        recordDeletedAt(record!) == null &&
                        context.watch<AuthController>().permits(
                          Ability.claimGame,
                        )) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: mutating
                            ? null
                            : () => _mutate(() async {
                                await provider.claimGame(widget.id);
                              }),
                        icon: mutating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.download),
                        label: const Text('Получить экземпляр'),
                      ),
                    ],
                    if (recordDeletedAt(record!) != null &&
                        context.watch<AuthController>().permits(
                          Ability.restore,
                        )) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: mutating
                            ? null
                            : () => _mutate(() async {
                                await provider.restore(widget.kind, widget.id);
                              }),
                        icon: const Icon(Icons.restore),
                        label: const Text('Восстановить'),
                      ),
                      if (context.watch<AuthController>().permits(
                        Ability.permanentDelete,
                      ))
                        OutlinedButton(
                          onPressed: mutating
                              ? null
                              : () async {
                                  if (!await confirmPermanentDelete(
                                    context,
                                    recordTitle(record!),
                                  )) {
                                    return;
                                  }
                                  await _mutate(
                                    () => provider.delete(
                                      widget.kind,
                                      widget.id,
                                      permanent: true,
                                    ),
                                    leave: true,
                                  );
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

  Map<String, String> _details(
    Object item,
    CatalogProvider provider,
  ) => switch (item) {
    Game game => {
      'Артикул': game.sku,
      'Описание': game.description,
      'Жанры': game.genreIds
          .map(
            (id) =>
                (provider.byId(CatalogKind.genres, id) as Genre?)?.name ?? '—',
          )
          .join(', '),
      'Платформа': game.platform,
      'Год выпуска': '${game.releaseYear}',
      'Издатель':
          (provider.byId(CatalogKind.publishers, game.publisherId)
                  as Publisher?)
              ?.name ??
          '—',
      'Разработчики': game.developerIds
          .map(
            (id) =>
                (provider.byId(CatalogKind.developers, id) as Developer?)
                    ?.name ??
                '—',
          )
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
      'Игры студии': relatedGames,
    },
    Genre genre => {'Описание': genre.description, 'Игры жанра': relatedGames},
    Publisher publisher => {
      'Страна': publisher.country,
      'Год основания': '${publisher.foundedYear}',
      'Почта': publisher.email,
      'Сайт': publisher.website,
      'Студии-партнёры': publisher.developerIds
          .map(
            (id) =>
                (provider.byId(CatalogKind.developers, id) as Developer?)
                    ?.name ??
                '—',
          )
          .join(', '),
      'Игры издателя': relatedGames,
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
