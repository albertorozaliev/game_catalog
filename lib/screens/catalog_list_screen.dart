import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/developer.dart';
import '../models/game.dart';
import '../models/genre.dart';
import '../models/page.dart';
import '../models/player.dart';
import '../models/publisher.dart';
import '../repositories/catalog_repository.dart';
import '../state/catalog_provider.dart';
import '../widgets/catalog_dialogs.dart';
import '../widgets/entity_table.dart';
import '../widgets/pagination.dart';

class CatalogListScreen extends StatefulWidget {
  final CatalogKind kind;
  const CatalogListScreen({super.key, required this.kind});
  @override
  State<CatalogListScreen> createState() => _CatalogListScreenState();
}

class _CatalogListScreenState extends State<CatalogListScreen> {
  final searchController = TextEditingController();
  String? lastGameUrl;
  String search = '';
  final filters = <String, String>{};
  String sortField = 'name';
  bool ascending = true;
  bool showDeleted = false;
  int pageIndex = 0;
  int pageSize = 10;
  int filterRevision = 0;
  final selectedIds = <int>{};

  @override
  void initState() {
    super.initState();
    sortField = widget.kind == CatalogKind.games
        ? 'title'
        : widget.kind == CatalogKind.players
        ? 'fullName'
        : 'name';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.kind != CatalogKind.games) return;
    final uri = GoRouterState.of(context).uri;
    if (uri.path != '/games' || uri.toString() == lastGameUrl) return;
    lastGameUrl = uri.toString();
    final query = uri.queryParameters;
    search = query['search'] ?? '';
    searchController.text = search;
    filters.clear();
    for (final key in [
      'genreId',
      'developerId',
      'publisherId',
      'platform',
      'ageRating',
      'yearMin',
      'yearMax',
      'priceMin',
      'priceMax',
    ]) {
      if (query[key]?.isNotEmpty == true) filters[key] = query[key]!;
    }
    final oldGenre = query['genre'];
    if (oldGenre != null && filters['genreId'] == null) {
      for (final genre in context.read<CatalogProvider>().genres.getAll()) {
        if (genre.name == oldGenre) filters['genreId'] = '${genre.id}';
      }
    }
    if (query['minYear'] != null) filters['yearMin'] = query['minYear']!;
    if (query['maxYear'] != null) filters['yearMax'] = query['maxYear']!;
    sortField =
        [
          'title',
          'year',
          'price',
          'rating',
          'copiesAvailable',
        ].contains(query['sort'])
        ? query['sort']!
        : 'title';
    ascending = query['order'] != 'desc';
    pageSize = [10, 25, 50].contains(int.tryParse(query['size'] ?? ''))
        ? int.parse(query['size']!)
        : 10;
    pageIndex = int.tryParse(query['page'] ?? '') ?? 0;
    if (pageIndex < 0) pageIndex = 0;
    showDeleted = query['deleted'] == 'true';
    filterRevision++;
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  void _syncGameUrl() {
    if (widget.kind != CatalogKind.games) return;
    final query = <String, String>{};
    if (search.isNotEmpty) query['search'] = search;
    for (final entry in filters.entries) {
      if (entry.value.isNotEmpty) query[entry.key] = entry.value;
    }
    query['sort'] = sortField;
    query['order'] = ascending ? 'asc' : 'desc';
    query['page'] = '$pageIndex';
    query['size'] = '$pageSize';
    if (showDeleted) query['deleted'] = 'true';
    final url = Uri(path: '/games', queryParameters: query).toString();
    if (url == lastGameUrl) return;
    lastGameUrl = url;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && GoRouterState.of(context).uri.path == '/games') {
        context.go(url);
      }
    });
  }

  void _changeFilters(String key, String value) => setState(() {
    filters[key] = value;
    pageIndex = 0;
    selectedIds.clear();
  });
  void _sort(String field) => setState(() {
    if (sortField == field) {
      ascending = !ascending;
    } else {
      sortField = field;
      ascending = true;
    }
    pageIndex = 0;
  });
  Future<void> _delete(
    CatalogProvider provider,
    List<Object> records, {
    bool permanent = false,
  }) async {
    if (records.isEmpty) return;
    if (permanent &&
        !await confirmPermanentDelete(
          context,
          records.length == 1
              ? recordTitle(records.first)
              : '${records.length} записей',
        )) {
      return;
    }
    final messages = <String>[];
    for (final record in records) {
      final message = await provider.delete(
        widget.kind,
        recordId(record),
        permanent: permanent,
      );
      if (message != null) messages.add(message);
    }
    if (!mounted) return;
    setState(selectedIds.clear);
    if (messages.isNotEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(messages.first)));
    }
  }

  Future<void> _restore(CatalogProvider provider, Object record) async {
    final message = await provider.restore(widget.kind, recordId(record));
    if (mounted && message != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatalogProvider>();
    final query = search.trim().toLowerCase();
    final all = provider.all(widget.kind).where((record) {
      if ((recordDeletedAt(record) != null) != showDeleted) return false;
      if (query.isNotEmpty && !_searchText(record, provider).contains(query)) {
        return false;
      }
      return _matchesFilters(record, provider);
    }).toList();
    all.sort((a, b) {
      final first = _sortValue(a, sortField);
      final second = _sortValue(b, sortField);
      final comparison = first is num && second is num
          ? first.compareTo(second)
          : first.toString().toLowerCase().compareTo(
              second.toString().toLowerCase(),
            );
      return ascending ? comparison : -comparison;
    });
    final totalPages = all.isEmpty ? 1 : (all.length / pageSize).ceil();
    if (pageIndex >= totalPages) pageIndex = totalPages - 1;
    _syncGameUrl();
    final page = AppPage<Object>(
      content: all.skip(pageIndex * pageSize).take(pageSize).toList(),
      currentPage: pageIndex,
      pageSize: pageSize,
      totalElements: all.length,
    );
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final mobile = constraints.maxWidth < 740;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.kind == CatalogKind.games
                          ? 'Каталог игр'
                          : widget.kind.label,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: () => context.go('/${widget.kind.path}/new'),
                    icon: const Icon(Icons.add),
                    label: const Text('Добавить'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                key: ValueKey('${widget.kind.name}-search'),
                controller: searchController,
                decoration: const InputDecoration(
                  labelText: 'Поиск',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() {
                  search = value;
                  pageIndex = 0;
                }),
              ),
              const SizedBox(height: 12),
              _filterPanel(provider),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Показывать удалённые записи'),
                value: showDeleted,
                onChanged: (value) => setState(() {
                  showDeleted = value;
                  pageIndex = 0;
                  selectedIds.clear();
                }),
              ),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Выбрано: ${selectedIds.length}'),
                  FilledButton.icon(
                    onPressed: selectedIds.isEmpty
                        ? null
                        : () {
                            final chosen = provider
                                .all(widget.kind)
                                .where(
                                  (record) =>
                                      selectedIds.contains(recordId(record)),
                                )
                                .toList();
                            _delete(provider, chosen, permanent: showDeleted);
                          },
                    icon: const Icon(Icons.delete),
                    label: Text(
                      showDeleted
                          ? 'Удалить выбранные навсегда'
                          : 'Удалить выбранные',
                    ),
                  ),
                  Text('Всего: ${page.totalElements}'),
                  if (mobile)
                    DropdownButton<String>(
                      value: sortField,
                      items: _columns(provider)
                          .where((c) => c.sortField != null)
                          .map(
                            (c) => DropdownMenuItem(
                              value: c.sortField!,
                              child: Text(c.title),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value != null) _sort(value);
                      },
                    ),
                  if (mobile)
                    IconButton(
                      onPressed: () => _sort(sortField),
                      icon: Icon(
                        ascending ? Icons.arrow_upward : Icons.arrow_downward,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (page.content.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text('Записи не найдены')),
                )
              else if (mobile)
                for (final record in page.content)
                  Card(
                    child: ListTile(
                      leading: Checkbox(
                        value: selectedIds.contains(recordId(record)),
                        onChanged: (value) => setState(() {
                          if (value == true) {
                            selectedIds.add(recordId(record));
                          } else {
                            selectedIds.remove(recordId(record));
                          }
                        }),
                      ),
                      title: Text(recordTitle(record)),
                      subtitle: Text(_subtitle(record, provider)),
                      onTap: () => context.go(
                        '/${widget.kind.path}/${recordId(record)}',
                      ),
                      trailing: _actions(record, provider),
                    ),
                  )
              else
                EntityTable<Object>(
                  items: page.content,
                  columns: _columns(provider),
                  getId: recordId,
                  selectedIds: selectedIds,
                  onSelectionChanged: (ids) => setState(() {
                    selectedIds
                      ..clear()
                      ..addAll(ids);
                  }),
                  sortField: sortField,
                  ascending: ascending,
                  onSort: _sort,
                  onRowTap: (record) =>
                      context.go('/${widget.kind.path}/${recordId(record)}'),
                  actionsBuilder: (record) => _actions(record, provider),
                ),
              const SizedBox(height: 12),
              Pagination<Object>(
                page: page,
                onPageChanged: (value) => setState(() => pageIndex = value),
                onPageSizeChanged: (value) => setState(() {
                  pageSize = value;
                  pageIndex = 0;
                }),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _actions(Object record, CatalogProvider provider) => Wrap(
    spacing: 0,
    children: [
      if (showDeleted)
        IconButton(
          tooltip: 'Восстановить',
          icon: const Icon(Icons.restore),
          onPressed: () => _restore(provider, record),
        )
      else
        IconButton(
          tooltip: 'Изменить',
          icon: const Icon(Icons.edit),
          onPressed: () =>
              context.go('/${widget.kind.path}/${recordId(record)}/edit'),
        ),
      IconButton(
        tooltip: showDeleted ? 'Удалить навсегда' : 'Удалить',
        icon: Icon(showDeleted ? Icons.delete_forever : Icons.delete_outline),
        onPressed: () => _delete(provider, [record], permanent: showDeleted),
      ),
    ],
  );

  Widget _filterPanel(CatalogProvider provider) {
    final options = <String, List<MapEntry<String, String>>>{};
    if (widget.kind == CatalogKind.games) {
      options['genreId'] = provider
          .active(CatalogKind.genres)
          .map((item) => MapEntry('${recordId(item)}', recordTitle(item)))
          .toList();
      options['developerId'] = provider
          .active(CatalogKind.developers)
          .map((item) => MapEntry('${recordId(item)}', recordTitle(item)))
          .toList();
      options['publisherId'] = provider
          .active(CatalogKind.publishers)
          .map((item) => MapEntry('${recordId(item)}', recordTitle(item)))
          .toList();
      options['platform'] = provider.games
          .getAll()
          .map((g) => g.platform)
          .toSet()
          .map((v) => MapEntry(v, v))
          .toList();
      options['ageRating'] = provider.games
          .getAll()
          .map((g) => '${g.ageRating}')
          .toSet()
          .map((v) => MapEntry(v, '$v+'))
          .toList();
    } else if (widget.kind == CatalogKind.developers) {
      options['country'] = provider.developers
          .getAll()
          .map((d) => d.country)
          .toSet()
          .map((v) => MapEntry(v, v))
          .toList();
    } else if (widget.kind == CatalogKind.publishers) {
      options['country'] = provider.publishers
          .getAll()
          .map((p) => p.country)
          .toSet()
          .map((v) => MapEntry(v, v))
          .toList();
    } else if (widget.kind == CatalogKind.genres) {
      options['hasGames'] = [
        const MapEntry('yes', 'Есть игры'),
        const MapEntry('no', 'Без игр'),
      ];
    } else {
      options['country'] = provider.players
          .getAll()
          .map((p) => p.profile.country)
          .toSet()
          .map((v) => MapEntry(v, v))
          .toList();
      options['platform'] = provider.players
          .getAll()
          .map((p) => p.profile.favoritePlatform)
          .toSet()
          .map((v) => MapEntry(v, v))
          .toList();
    }
    const labels = {
      'genreId': 'Жанр',
      'developerId': 'Разработчик',
      'publisherId': 'Издатель',
      'platform': 'Платформа',
      'ageRating': 'Возраст',
      'country': 'Страна',
      'hasGames': 'Связанные игры',
    };
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final entry in options.entries)
          SizedBox(
            width: 175,
            child: DropdownButtonFormField<String>(
              isExpanded: true,
              key: ValueKey('${widget.kind.name}-${entry.key}-$filterRevision'),
              initialValue: filters[entry.key]?.isNotEmpty == true
                  ? filters[entry.key]
                  : null,
              decoration: InputDecoration(
                labelText: labels[entry.key],
                border: const OutlineInputBorder(),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('Все')),
                ...entry.value.map(
                  (option) => DropdownMenuItem(
                    value: option.key,
                    child: Text(option.value, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
              onChanged: (value) => _changeFilters(entry.key, value ?? ''),
            ),
          ),
        if ([
          CatalogKind.games,
          CatalogKind.developers,
          CatalogKind.publishers,
        ].contains(widget.kind)) ...[
          _rangeField('yearMin', 'Год от'),
          _rangeField('yearMax', 'Год до'),
        ],
        if (widget.kind == CatalogKind.games) ...[
          _rangeField('priceMin', 'Цена от'),
          _rangeField('priceMax', 'Цена до'),
        ],
        OutlinedButton.icon(
          onPressed: () => setState(() {
            filters.clear();
            filterRevision++;
            pageIndex = 0;
            selectedIds.clear();
          }),
          icon: const Icon(Icons.clear),
          label: const Text('Сбросить фильтры'),
        ),
      ],
    );
  }

  Widget _rangeField(String key, String label) => SizedBox(
    width: 110,
    child: TextFormField(
      key: ValueKey('${widget.kind.name}-$key-$filterRevision'),
      initialValue: filters[key],
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: (value) => _changeFilters(key, value),
    ),
  );

  bool _matchesFilters(Object record, CatalogProvider provider) {
    bool eq(String key, String value) =>
        (filters[key]?.isEmpty ?? true) || filters[key] == value;
    bool range(String prefix, num value) {
      final min = num.tryParse(filters['${prefix}Min'] ?? '');
      final max = num.tryParse(filters['${prefix}Max'] ?? '');
      return (min == null || value >= min) && (max == null || value <= max);
    }

    return switch (record) {
      Game g =>
        ((filters['genreId']?.isEmpty ?? true) ||
                g.genreIds.contains(int.tryParse(filters['genreId']!) ?? -1)) &&
            ((filters['developerId']?.isEmpty ?? true) ||
                g.developerIds.contains(
                  int.tryParse(filters['developerId']!) ?? -1,
                )) &&
            eq('publisherId', '${g.publisherId}') &&
            eq('platform', g.platform) &&
            eq('ageRating', '${g.ageRating}') &&
            range('year', g.releaseYear) &&
            range('price', g.price),
      Developer d => eq('country', d.country) && range('year', d.foundedYear),
      Publisher p => eq('country', p.country) && range('year', p.foundedYear),
      Genre g =>
        (filters['hasGames']?.isEmpty ?? true) ||
            (filters['hasGames'] == 'yes') ==
                provider.games.getAll().any(
                  (game) => game.genreIds.contains(g.id),
                ),
      Player p =>
        eq('country', p.profile.country) &&
            eq('platform', p.profile.favoritePlatform),
      _ => true,
    };
  }

  String _searchText(
    Object record,
    CatalogProvider provider,
  ) => switch (record) {
    Game game =>
      '${game.title} ${game.sku} ${game.genre} ${game.platform} '
              '${game.genreIds.map((id) => provider.genres.getById(id)?.name).join(' ')} '
              '${game.developerIds.map((id) => provider.developers.getById(id)?.name).join(' ')} '
              '${provider.publishers.getById(game.publisherId)?.name}'
          .toLowerCase(),
    Developer value =>
      '${value.name} ${value.country} ${value.description}'.toLowerCase(),
    Genre value => '${value.name} ${value.description}'.toLowerCase(),
    Publisher value =>
      '${value.name} ${value.country} ${value.email}'.toLowerCase(),
    Player value =>
      '${value.fullName} ${value.username} ${value.email} '
              '${value.profile.country} ${value.profile.favoritePlatform}'
          .toLowerCase(),
    _ => '',
  };
  Comparable<Object> _sortValue(Object record, String field) =>
      switch (record) {
        Game g => switch (field) {
          'year' => g.releaseYear,
          'price' => g.price,
          'rating' => g.rating,
          'copiesAvailable' => g.copiesAvailable,
          _ => g.title,
        },
        Developer d => switch (field) {
          'country' => d.country,
          'year' => d.foundedYear,
          _ => d.name,
        },
        Genre g => g.name,
        Publisher p => switch (field) {
          'country' => p.country,
          'year' => p.foundedYear,
          _ => p.name,
        },
        Player p => switch (field) {
          'country' => p.profile.country,
          'username' => p.username,
          _ => p.fullName,
        },
        _ => '',
      };
  String _subtitle(Object record, CatalogProvider provider) => switch (record) {
    Game g => '${g.genre} • ${g.platform} • ${g.releaseYear} • ${g.price} ₽',
    Developer d => '${d.country} • основана в ${d.foundedYear}',
    Genre g =>
      '${g.description} • игр: ${provider.games.getAll().where((game) => game.genreIds.contains(g.id)).length}',
    Publisher p => '${p.country} • основан в ${p.foundedYear}',
    Player p =>
      '${p.username} • ${p.profile.country} • ${p.profile.favoritePlatform}',
    _ => '',
  };
  List<EntityTableColumn<Object>> _columns(CatalogProvider provider) =>
      switch (widget.kind) {
        CatalogKind.games => [
          EntityTableColumn(
            title: 'Название',
            sortField: 'title',
            builder: (r) => Text((r as Game).title),
          ),
          EntityTableColumn(
            title: 'Жанр',
            builder: (r) => Text((r as Game).genre),
          ),
          EntityTableColumn(
            title: 'Платформа',
            builder: (r) => Text((r as Game).platform),
          ),
          EntityTableColumn(
            title: 'Год',
            sortField: 'year',
            numeric: true,
            builder: (r) => Text('${(r as Game).releaseYear}'),
          ),
          EntityTableColumn(
            title: 'Цена',
            sortField: 'price',
            numeric: true,
            builder: (r) => Text('${(r as Game).price.toStringAsFixed(2)} ₽'),
          ),
          EntityTableColumn(
            title: 'Рейтинг',
            sortField: 'rating',
            numeric: true,
            builder: (r) => Text('${(r as Game).rating}'),
          ),
        ],
        CatalogKind.developers => [
          EntityTableColumn(
            title: 'Название',
            sortField: 'name',
            builder: (r) => Text((r as Developer).name),
          ),
          EntityTableColumn(
            title: 'Страна',
            sortField: 'country',
            builder: (r) => Text((r as Developer).country),
          ),
          EntityTableColumn(
            title: 'Год',
            sortField: 'year',
            builder: (r) => Text('${(r as Developer).foundedYear}'),
          ),
        ],
        CatalogKind.genres => [
          EntityTableColumn(
            title: 'Жанр',
            sortField: 'name',
            builder: (r) => Text((r as Genre).name),
          ),
          EntityTableColumn(
            title: 'Описание',
            builder: (r) => Text((r as Genre).description),
          ),
        ],
        CatalogKind.publishers => [
          EntityTableColumn(
            title: 'Издатель',
            sortField: 'name',
            builder: (r) => Text((r as Publisher).name),
          ),
          EntityTableColumn(
            title: 'Страна',
            sortField: 'country',
            builder: (r) => Text((r as Publisher).country),
          ),
          EntityTableColumn(
            title: 'Год',
            sortField: 'year',
            builder: (r) => Text('${(r as Publisher).foundedYear}'),
          ),
        ],
        CatalogKind.players => [
          EntityTableColumn(
            title: 'Имя',
            sortField: 'fullName',
            builder: (r) => Text((r as Player).fullName),
          ),
          EntityTableColumn(
            title: 'Никнейм',
            sortField: 'username',
            builder: (r) => Text((r as Player).username),
          ),
          EntityTableColumn(
            title: 'Страна',
            sortField: 'country',
            builder: (r) => Text((r as Player).profile.country),
          ),
        ],
      };
}
