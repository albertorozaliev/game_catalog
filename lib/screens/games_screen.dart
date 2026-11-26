import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/game.dart';
import '../models/page.dart';
import '../state/game_provider.dart';
import '../widgets/entity_table.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  final Set<int> _selectedIds = {};

  Future<String?> _askDelete(BuildContext context, int count) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удаление игр'),
        content: Text(
          'Выбрано игр: $count.\n'
          'Как именно удалить записи?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Отмена'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'soft'),
            child: const Text('В корзину'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'hard'),
            child: const Text('Удалить навсегда'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteSelected(GameProvider provider) async {
    if (_selectedIds.isEmpty) return;

    final action = await _askDelete(context, _selectedIds.length);
    if (!mounted || action == null) return;

    final ids = _selectedIds.toList();

    if (action == 'soft') {
      provider.deleteSelectedGames(ids);
    } else {
      for (final id in ids) {
        provider.permanentlyDeleteGame(id);
      }
    }

    setState(_selectedIds.clear);
  }

  Future<void> _deleteOne(
    BuildContext context,
    GameProvider provider,
    Game game,
  ) async {
    final action = await _askDelete(context, 1);
    if (!context.mounted || action == null) return;

    if (action == 'soft') {
      provider.deleteGame(game.id);
    } else {
      provider.permanentlyDeleteGame(game.id);
    }

    setState(() => _selectedIds.remove(game.id));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GameProvider>();
    final page = provider.currentPageData;
    final games = page.content;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Каталог игр',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),

              _DebouncedSearchField(
                key: const ValueKey('games-search'),
                initialValue: provider.searchQuery,
                hint: 'Поиск по названию или жанру...',
                onChanged: provider.setSearch,
              ),

              const SizedBox(height: 12),
              _GameFilters(provider: provider),

              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Показывать удалённые игры'),
                value: provider.showDeleted,
                onChanged: (value) {
                  setState(_selectedIds.clear);
                  provider.setShowDeleted(value);
                },
              ),

              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Выбрано: ${_selectedIds.length}'),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                    onPressed: _selectedIds.isEmpty
                        ? null
                        : () => _deleteSelected(provider),
                    icon: const Icon(Icons.delete),
                    label: const Text('Удалить выбранные'),
                  ),
                  const Spacer(),
                  Text('Всего: ${page.totalElements}'),
                ],
              ),

              const SizedBox(height: 12),
              Expanded(
                child: games.isEmpty
                    ? const Center(
                        child: Text('Игры не найдены'),
                      )
                    : isMobile
                        ? ListView.builder(
                            itemCount: games.length,
                            itemBuilder: (context, index) {
                              final game = games[index];
                              return _GameListCard(
                                game: game,
                                selected: _selectedIds.contains(game.id),
                                showDeleted: provider.showDeleted,
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedIds.add(game.id);
                                    } else {
                                      _selectedIds.remove(game.id);
                                    }
                                  });
                                },
                                onTap: () {
                                  context.go('/games/${game.id}');
                                },
                                onRestore: () {
                                  provider.restoreGame(game.id);
                                },
                                onDelete: () {
                                  _deleteOne(context, provider, game);
                                },
                              );
                            },
                          )
                        : EntityTable<Game>(
                            items: games,
                            getId: (game) => game.id,
                            selectedIds: _selectedIds,
                            onSelectionChanged: (ids) {
                              setState(() {
                                _selectedIds
                                  ..clear()
                                  ..addAll(ids);
                              });
                            },
                            sortField: provider.sortField,
                            ascending: provider.ascending,
                            onSort: provider.setSort,
                            onRowTap: (game) {
                              context.go('/games/${game.id}');
                            },
                            columns: [
                              EntityTableColumn<Game>(
                                title: 'Название',
                                sortField: 'title',
                                builder: (game) => Text(game.title),
                              ),
                              EntityTableColumn<Game>(
                                title: 'Жанр',
                                builder: (game) => Text(game.genre),
                              ),
                              EntityTableColumn<Game>(
                                title: 'Платформа',
                                builder: (game) => Text(game.platform),
                              ),
                              EntityTableColumn<Game>(
                                title: 'Год',
                                sortField: 'year',
                                numeric: true,
                                builder: (game) =>
                                    Text('${game.releaseYear}'),
                              ),
                              EntityTableColumn<Game>(
                                title: 'Цена',
                                sortField: 'price',
                                numeric: true,
                                builder: (game) =>
                                    Text('${game.price.toStringAsFixed(2)} ₽'),
                              ),
                              EntityTableColumn<Game>(
                                title: 'Рейтинг',
                                sortField: 'rating',
                                numeric: true,
                                builder: (game) =>
                                    Text(game.rating.toString()),
                              ),
                            ],
                            actionsBuilder: (game) {
                              if (provider.showDeleted) {
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Восстановить',
                                      icon: const Icon(Icons.restore),
                                      onPressed: () {
                                        provider.restoreGame(game.id);
                                      },
                                    ),
                                    IconButton(
                                      tooltip: 'Удалить навсегда',
                                      icon: const Icon(
                                        Icons.delete_forever,
                                      ),
                                      onPressed: () {
                                        _deleteOne(
                                          context,
                                          provider,
                                          game,
                                        );
                                      },
                                    ),
                                  ],
                                );
                              }

                              return IconButton(
                                tooltip: 'Удалить',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () {
                                  _deleteOne(context, provider, game);
                                },
                              );
                            },
                          ),
              ),

              const SizedBox(height: 12),
              _PageControls<Game>(
                page: page,
                pageSize: provider.pageSize,
                onPageChanged: provider.setPage,
                onPageSizeChanged: provider.setPageSize,
              ),
            ],
          ),
        );
      },
    );
  }
}



class _GameFilters extends StatelessWidget {
  final GameProvider provider;

  const _GameFilters({required this.provider});

  @override
  Widget build(BuildContext context) {
    const genres = [
      'RPG',
      'Action',
      'Adventure',
      'Horror',
      'Sandbox',
    ];

    const platforms = [
      'PC',
      'PS5',
      'Xbox',
      'Nintendo Switch',
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SizedBox(
          width: 190,
          child: DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: provider.selectedGenre,
            decoration: const InputDecoration(
              labelText: 'Жанр',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Все жанры'),
              ),
              ...genres.map(
                (genre) => DropdownMenuItem<String?>(
                  value: genre,
                  child: Text(genre),
                ),
              ),
            ],
            onChanged: provider.setGenre,
          ),
        ),
        SizedBox(
          width: 210,
          child: DropdownButtonFormField<String?>(
            isExpanded: true,
            initialValue: provider.selectedPlatform,
            decoration: const InputDecoration(
              labelText: 'Платформа',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text('Все платформы'),
              ),
              ...platforms.map(
                (platform) => DropdownMenuItem<String?>(
                  value: platform,
                  child: Text(platform),
                ),
              ),
            ],
            onChanged: provider.setPlatform,
          ),
        ),
        SizedBox(
          width: 120,
          child: TextFormField(
            key: ValueKey('min-${provider.minYear}'),
            initialValue: provider.minYear?.toString() ?? '',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Год от',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onFieldSubmitted: (value) {
              provider.setYearRange(
                int.tryParse(value),
                provider.maxYear,
              );
            },
          ),
        ),
        SizedBox(
          width: 120,
          child: TextFormField(
            key: ValueKey('max-${provider.maxYear}'),
            initialValue: provider.maxYear?.toString() ?? '',
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Год до',
              border: OutlineInputBorder(),
              isDense: true,
            ),
            onFieldSubmitted: (value) {
              provider.setYearRange(
                provider.minYear,
                int.tryParse(value),
              );
            },
          ),
        ),
        OutlinedButton.icon(
          onPressed: provider.clearFilters,
          icon: const Icon(Icons.clear),
          label: const Text('Сбросить фильтры'),
        ),
      ],
    );
  }
}

class _GameListCard extends StatelessWidget {
  final Game game;
  final bool selected;
  final bool showDeleted;
  final ValueChanged<bool> onSelected;
  final VoidCallback onTap;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  const _GameListCard({
    required this.game,
    required this.selected,
    required this.showDeleted,
    required this.onSelected,
    required this.onTap,
    required this.onRestore,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: Checkbox(
          value: selected,
          onChanged: (value) => onSelected(value ?? false),
        ),
        title: Text(game.title),
        subtitle: Text(
          '${game.genre} • ${game.platform} • ${game.releaseYear}\n'
          'Рейтинг: ${game.rating} • Цена: ${game.price} ₽',
        ),
        isThreeLine: true,
        onTap: onTap,
        trailing: showDeleted
            ? PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'restore') onRestore();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'restore',
                    child: Text('Восстановить'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Удалить навсегда'),
                  ),
                ],
              )
            : IconButton(
                tooltip: 'Удалить',
                icon: const Icon(Icons.delete_outline),
                onPressed: onDelete,
              ),
      ),
    );
  }
}

class _DebouncedSearchField extends StatefulWidget {
  final String initialValue;
  final String hint;
  final ValueChanged<String> onChanged;

  const _DebouncedSearchField({
    super.key,
    required this.initialValue,
    required this.hint,
    required this.onChanged,
  });

  @override
  State<_DebouncedSearchField> createState() =>
      _DebouncedSearchFieldState();
}

class _DebouncedSearchFieldState extends State<_DebouncedSearchField> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant _DebouncedSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialValue != widget.initialValue &&
        widget.initialValue != _controller.text) {
      _controller.text = widget.initialValue;
    }
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 400),
      () => widget.onChanged(value),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: _onChanged,
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const Icon(Icons.search),
        border: const OutlineInputBorder(),
      ),
    );
  }
}

class _PageControls<T> extends StatelessWidget {
  final AppPage<T> page;
  final int pageSize;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  const _PageControls({
    required this.page,
    required this.pageSize,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    final lastPage = page.totalPages - 1;

    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text('На странице:'),
        DropdownButton<int>(
          value: pageSize,
          items: const [10, 25, 50]
              .map(
                (size) => DropdownMenuItem(
                  value: size,
                  child: Text('$size'),
                ),
              )
              .toList(),
          onChanged: (value) {
            if (value != null) onPageSizeChanged(value);
          },
        ),
        IconButton(
          tooltip: 'Первая страница',
          onPressed: page.hasPrevious ? () => onPageChanged(0) : null,
          icon: const Icon(Icons.first_page),
        ),
        IconButton(
          tooltip: 'Предыдущая страница',
          onPressed: page.hasPrevious
              ? () => onPageChanged(page.currentPage - 1)
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text('${page.currentPage + 1} / ${page.totalPages}'),
        IconButton(
          tooltip: 'Следующая страница',
          onPressed: page.hasNext
              ? () => onPageChanged(page.currentPage + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
        IconButton(
          tooltip: 'Последняя страница',
          onPressed: page.hasNext ? () => onPageChanged(lastPage) : null,
          icon: const Icon(Icons.last_page),
        ),
        Text('Всего записей: ${page.totalElements}'),
      ],
    );
  }
}