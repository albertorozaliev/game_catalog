import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/developer.dart';
import '../models/game.dart';
import '../models/genre.dart';
import '../models/page.dart';
import '../models/player.dart';
import '../models/publisher.dart';
import '../network/app_exception.dart';
import '../network/request_handle.dart';
import '../repositories/catalog_repository.dart';
import '../state/catalog_provider.dart';
import '../state/auth_controller.dart';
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
  final filters = <String, String>{};
  final selectedIds = <String>{};
  Timer? searchTimer;
  RequestHandle? pending;
  int generation = 0;
  AppPage<Object>? page;
  AppException? error;
  bool loading = true;
  bool mutating = false;
  bool ascending = true;
  bool showDeleted = false;
  int pageIndex = 0;
  int pageSize = 10;
  int filterRevision = 0;
  String sortField = 'name';
  String? lastGameUrl;

  @override
  void initState() {
    super.initState();
    sortField = widget.kind == CatalogKind.games
        ? 'title'
        : widget.kind == CatalogKind.players
        ? 'fullName'
        : 'name';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load();
      context.read<CatalogProvider>().loadReferences().catchError(
        (Object _) {},
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.kind != CatalogKind.games) return;
    final uri = GoRouterState.of(context).uri;
    if (uri.path != '/games' || uri.toString() == lastGameUrl) return;
    lastGameUrl = uri.toString();
    final query = uri.queryParameters;
    searchController.text = query['search'] ?? '';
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
    generation++;
    pending?.cancel();
    searchTimer?.cancel();
    searchController.dispose();
    super.dispose();
  }

  Map<String, dynamic> _query() => {
    'search': searchController.text.trim(),
    ...filters,
    'sort': sortField,
    'order': ascending ? 'asc' : 'desc',
    'page': pageIndex,
    'pageSize': pageSize,
    'deleted': showDeleted,
  };
  void _syncGameUrl() {
    if (widget.kind != CatalogKind.games) return;
    final query = <String, String>{};
    if (searchController.text.isNotEmpty) {
      query['search'] = searchController.text;
    }
    for (final entry in filters.entries) {
      if (entry.value.isNotEmpty) query[entry.key] = entry.value;
    }
    query.addAll({
      'sort': sortField,
      'order': ascending ? 'asc' : 'desc',
      'page': '$pageIndex',
      'size': '$pageSize',
    });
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

  Future<void> _load() async {
    final provider = context.read<CatalogProvider>();
    pending?.cancel();
    final handle = RequestHandle();
    pending = handle;
    final sequence = ++generation;
    setState(() {
      loading = true;
      error = null;
      page = null;
    });
    _syncGameUrl();
    try {
      final result = await provider.fetchPage(
        widget.kind,
        _query(),
        handle: handle,
      );
      if (!mounted || sequence != generation) return;
      if (result.content.isEmpty && result.totalElements > 0 && pageIndex > 0) {
        pageIndex = result.totalPages - 1;
        await _load();
        return;
      }
      setState(() {
        page = result;
        loading = false;
      });
    } on RequestCancelledException {
      // A newer search or a disposed screen owns the visible state.
    } on AppException catch (failure) {
      if (mounted && sequence == generation) {
        setState(() {
          error = failure;
          loading = false;
        });
      }
    }
  }

  void _onSearch(String _) {
    pending?.cancel();
    generation++;
    searchTimer?.cancel();
    pageIndex = 0;
    searchTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _load();
    });
  }

  void _filter(String key, String value) {
    setState(() {
      filters[key] = value;
      pageIndex = 0;
      selectedIds.clear();
    });
    _load();
  }

  void _sort(String value) {
    setState(() {
      if (sortField == value) {
        ascending = !ascending;
      } else {
        sortField = value;
        ascending = true;
      }
      pageIndex = 0;
    });
    _load();
  }

  Future<void> _mutate(Future<void> Function() action) async {
    if (mutating) return;
    setState(() => mutating = true);
    try {
      await action();
      if (!mounted) return;
      selectedIds.clear();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Изменения сохранены на сервере')),
      );
      await _load();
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

  Future<void> _delete(List<String> ids, {bool permanent = false}) async {
    if (ids.isEmpty || mutating) return;
    if (permanent &&
        !await confirmPermanentDelete(
          context,
          ids.length == 1 ? 'запись №${ids.first}' : '${ids.length} записей',
        )) {
      return;
    }
    if (!mounted) return;
    final provider = context.read<CatalogProvider>();
    await _mutate(
      () => ids.length == 1
          ? provider.delete(widget.kind, ids.first, permanent: permanent)
          : provider.bulkDelete(widget.kind, ids, permanent: permanent),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatalogProvider>();
    final records = page?.content ?? const <Object>[];
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final mobile = MediaQuery.sizeOf(context).width < 1200;
          final columns = constraints.maxWidth >= 600 ? 2 : 1;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    widget.kind == CatalogKind.games
                        ? 'Каталог игр'
                        : widget.kind.label,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  IconButton(
                    tooltip: 'Обновить',
                    onPressed: _load,
                    icon: const Icon(Icons.refresh),
                  ),
                  if (context.watch<AuthController>().permits(
                    Ability.editCatalog,
                  ))
                    FilledButton.icon(
                      onPressed: mutating
                          ? null
                          : () => context.go('/${widget.kind.path}/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Добавить'),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: searchController,
                key: ValueKey('${widget.kind.name}-search'),
                decoration: const InputDecoration(
                  labelText: 'Поиск',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: _onSearch,
              ),
              const SizedBox(height: 12),
              if (mobile)
                ExpansionTile(
                  title: const Text('Фильтры'),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 12),
                  children: [_filters(provider)],
                )
              else
                _filters(provider),
              if (context.watch<AuthController>().permits(Ability.restore))
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Показывать удалённые записи'),
                  value: showDeleted,
                  onChanged: (value) {
                    setState(() {
                      showDeleted = value;
                      pageIndex = 0;
                      selectedIds.clear();
                    });
                    _load();
                  },
                ),
              if (kDebugMode) _debugControls(provider),
              if (!loading && error == null)
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Выбрано: ${selectedIds.length}'),
                    if (context.watch<AuthController>().permits(
                      showDeleted
                          ? Ability.permanentDelete
                          : Ability.softDelete,
                    ))
                      FilledButton.icon(
                        onPressed: mutating || selectedIds.isEmpty
                            ? null
                            : () => _delete(
                                selectedIds.toList(),
                                permanent: showDeleted,
                              ),
                        icon: const Icon(Icons.delete),
                        label: Text(
                          showDeleted
                              ? 'Удалить выбранные навсегда'
                              : 'Удалить выбранные',
                        ),
                      ),
                    Text('Всего: ${page?.totalElements ?? 0}'),
                    if (mobile)
                      DropdownButton<String>(
                        value: sortField,
                        items: _columns()
                            .where((column) => column.sortField != null)
                            .map(
                              (column) => DropdownMenuItem(
                                value: column.sortField!,
                                child: Text(column.title),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) _sort(value);
                        },
                      ),
                    if (mobile)
                      IconButton(
                        tooltip: ascending
                            ? 'Сортировать по убыванию'
                            : 'Сортировать по возрастанию',
                        onPressed: () => _sort(sortField),
                        icon: Icon(
                          ascending ? Icons.arrow_upward : Icons.arrow_downward,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              if (loading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error != null)
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Не удалось загрузить ${widget.kind.label.toLowerCase()}. '
                        '${error!.message}',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Повторить'),
                      ),
                    ],
                  ),
                )
              else if (records.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(child: Text('${widget.kind.label} не найдены')),
                )
              else if (mobile)
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final record in records)
                      SizedBox(
                        width:
                            (constraints.maxWidth - 32 - (columns - 1) * 12) /
                            columns,
                        child: Card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ListTile(
                                leading:
                                    context.watch<AuthController>().permits(
                                      showDeleted
                                          ? Ability.permanentDelete
                                          : Ability.softDelete,
                                    )
                                    ? Checkbox(
                                        value: selectedIds.contains(
                                          recordId(record),
                                        ),
                                        onChanged: mutating
                                            ? null
                                            : (value) => setState(() {
                                                if (value == true) {
                                                  selectedIds.add(
                                                    recordId(record),
                                                  );
                                                } else {
                                                  selectedIds.remove(
                                                    recordId(record),
                                                  );
                                                }
                                              }),
                                      )
                                    : null,
                                title: Text(recordTitle(record)),
                                subtitle: Text(_subtitle(record)),
                                onTap: () => context.go(
                                  '/${widget.kind.path}/${recordId(record)}',
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                child: Align(
                                  alignment: Alignment.centerRight,
                                  child: _actions(record, provider),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                )
              else
                EntityTable<Object>(
                  items: records,
                  columns: _columns(),
                  getId: recordId,
                  selectedIds: selectedIds,
                  onSelectionChanged: (ids) {
                    if (!mutating) {
                      setState(() {
                        selectedIds
                          ..clear()
                          ..addAll(ids);
                      });
                    }
                  },
                  sortField: sortField,
                  ascending: ascending,
                  onSort: _sort,
                  onRowTap: (record) =>
                      context.go('/${widget.kind.path}/${recordId(record)}'),
                  actionsBuilder: (record) => _actions(record, provider),
                ),
              if (!loading && error == null && page != null) ...[
                const SizedBox(height: 12),
                Pagination<Object>(
                  page: page!,
                  onPageChanged: (value) {
                    setState(() => pageIndex = value);
                    _load();
                  },
                  onPageSizeChanged: (value) {
                    setState(() {
                      pageSize = value;
                      pageIndex = 0;
                    });
                    _load();
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _actions(Object record, CatalogProvider provider) => Wrap(
    children: [
      if (showDeleted &&
          context.read<AuthController>().permits(Ability.restore))
        IconButton(
          tooltip: 'Восстановить',
          icon: const Icon(Icons.restore),
          onPressed: mutating
              ? null
              : () => _mutate(() async {
                  await provider.restore(widget.kind, recordId(record));
                }),
        )
      else if (context.read<AuthController>().permits(Ability.editCatalog))
        IconButton(
          tooltip: 'Изменить',
          icon: const Icon(Icons.edit),
          onPressed: mutating
              ? null
              : () =>
                    context.go('/${widget.kind.path}/${recordId(record)}/edit'),
        ),
      if (context.read<AuthController>().permits(
        showDeleted ? Ability.permanentDelete : Ability.softDelete,
      ))
        IconButton(
          tooltip: showDeleted ? 'Удалить навсегда' : 'Удалить',
          icon: Icon(showDeleted ? Icons.delete_forever : Icons.delete_outline),
          onPressed: mutating
              ? null
              : () => _delete([recordId(record)], permanent: showDeleted),
        ),
      if (mutating)
        const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
    ],
  );

  Widget _debugControls(CatalogProvider provider) => Wrap(
    spacing: 12,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      const Text('Диагностика API:'),
      FilterChip(
        label: const Text('HTTP 500'),
        selected: provider.debugFail500,
        onSelected: (value) {
          provider.setDebug(fail500: value);
          _load();
        },
      ),
      DropdownButton<int>(
        value: provider.debugDelayMs,
        items: const [0, 1500]
            .map(
              (value) => DropdownMenuItem(
                value: value,
                child: Text(value == 0 ? 'Без задержки' : 'Задержка 1500 мс'),
              ),
            )
            .toList(),
        onChanged: (value) {
          if (value != null) {
            provider.setDebug(delayMs: value);
            _load();
          }
        },
      ),
    ],
  );

  Widget _filters(CatalogProvider provider) {
    final relations = <String, CatalogKind>{};
    if (widget.kind == CatalogKind.games) {
      relations.addAll({
        'genreId': CatalogKind.genres,
        'developerId': CatalogKind.developers,
        'publisherId': CatalogKind.publishers,
      });
    }
    const labels = {
      'genreId': 'Жанр',
      'developerId': 'Разработчик',
      'publisherId': 'Издатель',
    };
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (final entry in relations.entries)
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
                ...provider
                    .active(entry.value)
                    .map(
                      (record) => DropdownMenuItem(
                        value: recordId(record),
                        child: Text(
                          recordTitle(record),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
              ],
              onChanged: (value) => _filter(entry.key, value ?? ''),
            ),
          ),
        if (widget.kind == CatalogKind.games) ...[
          _textFilter('platform', 'Платформа'),
          _textFilter('ageRating', 'Возраст'),
          _textFilter('priceMin', 'Цена от'),
          _textFilter('priceMax', 'Цена до'),
        ],
        if ([
          CatalogKind.games,
          CatalogKind.developers,
          CatalogKind.publishers,
        ].contains(widget.kind)) ...[
          _textFilter('yearMin', 'Год от'),
          _textFilter('yearMax', 'Год до'),
        ],
        if ([
          CatalogKind.developers,
          CatalogKind.publishers,
          CatalogKind.players,
        ].contains(widget.kind))
          _textFilter('country', 'Страна'),
        if (widget.kind == CatalogKind.players)
          _textFilter('platform', 'Платформа'),
        if (widget.kind == CatalogKind.genres)
          SizedBox(
            width: 175,
            child: DropdownButtonFormField<String>(
              key: ValueKey('hasGames-$filterRevision'),
              isExpanded: true,
              initialValue: filters['hasGames']?.isNotEmpty == true
                  ? filters['hasGames']
                  : null,
              decoration: const InputDecoration(
                labelText: 'Связанные игры',
                border: OutlineInputBorder(),
              ),
              items: const [
                DropdownMenuItem(value: '', child: Text('Все')),
                DropdownMenuItem(value: 'yes', child: Text('Есть игры')),
                DropdownMenuItem(value: 'no', child: Text('Без игр')),
              ],
              onChanged: (value) => _filter('hasGames', value ?? ''),
            ),
          ),
        OutlinedButton.icon(
          onPressed: () {
            setState(() {
              filters.clear();
              filterRevision++;
              pageIndex = 0;
            });
            _load();
          },
          icon: const Icon(Icons.clear),
          label: const Text('Сбросить фильтры'),
        ),
      ],
    );
  }

  Widget _textFilter(String key, String label) => SizedBox(
    width: 120,
    child: TextFormField(
      key: ValueKey('${widget.kind.name}-$key-$filterRevision'),
      initialValue: filters[key],
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: (value) => _filter(key, value),
    ),
  );
  String _subtitle(Object record) => switch (record) {
    Game game =>
      '${game.genre} • ${game.platform} • ${game.releaseYear} • ${game.price} ₽',
    Developer developer => '${developer.country} • ${developer.foundedYear}',
    Genre genre => genre.description,
    Publisher publisher => '${publisher.country} • ${publisher.foundedYear}',
    Player player => '${player.username} • ${player.profile.country}',
    _ => '',
  };
  List<EntityTableColumn<Object>> _columns() => switch (widget.kind) {
    CatalogKind.games => [
      EntityTableColumn(
        title: 'Название',
        sortField: 'title',
        builder: (record) => Text((record as Game).title),
      ),
      EntityTableColumn(
        title: 'Жанр',
        builder: (record) => Text((record as Game).genre),
      ),
      EntityTableColumn(
        title: 'Год',
        sortField: 'year',
        builder: (record) => Text('${(record as Game).releaseYear}'),
      ),
      EntityTableColumn(
        title: 'Цена',
        sortField: 'price',
        builder: (record) => Text('${(record as Game).price} ₽'),
      ),
      EntityTableColumn(
        title: 'Рейтинг',
        sortField: 'rating',
        builder: (record) => Text('${(record as Game).rating}'),
      ),
    ],
    CatalogKind.developers => [
      EntityTableColumn(
        title: 'Название',
        sortField: 'name',
        builder: (record) => Text((record as Developer).name),
      ),
      EntityTableColumn(
        title: 'Страна',
        sortField: 'country',
        builder: (record) => Text((record as Developer).country),
      ),
      EntityTableColumn(
        title: 'Год',
        sortField: 'year',
        builder: (record) => Text('${(record as Developer).foundedYear}'),
      ),
    ],
    CatalogKind.genres => [
      EntityTableColumn(
        title: 'Жанр',
        sortField: 'name',
        builder: (record) => Text((record as Genre).name),
      ),
      EntityTableColumn(
        title: 'Описание',
        builder: (record) => Text((record as Genre).description),
      ),
    ],
    CatalogKind.publishers => [
      EntityTableColumn(
        title: 'Издатель',
        sortField: 'name',
        builder: (record) => Text((record as Publisher).name),
      ),
      EntityTableColumn(
        title: 'Страна',
        sortField: 'country',
        builder: (record) => Text((record as Publisher).country),
      ),
      EntityTableColumn(
        title: 'Год',
        sortField: 'year',
        builder: (record) => Text('${(record as Publisher).foundedYear}'),
      ),
    ],
    CatalogKind.players => [
      EntityTableColumn(
        title: 'Имя',
        sortField: 'fullName',
        builder: (record) => Text((record as Player).fullName),
      ),
      EntityTableColumn(
        title: 'Никнейм',
        sortField: 'username',
        builder: (record) => Text((record as Player).username),
      ),
      EntityTableColumn(
        title: 'Страна',
        sortField: 'country',
        builder: (record) => Text((record as Player).profile.country),
      ),
    ],
  };
}
