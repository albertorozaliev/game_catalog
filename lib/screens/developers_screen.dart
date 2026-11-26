import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/developer.dart';
import '../models/page.dart';
import '../state/developer_provider.dart';
import '../widgets/entity_table.dart';

class DevelopersScreen extends StatefulWidget {
  const DevelopersScreen({super.key});

  @override
  State<DevelopersScreen> createState() => _DevelopersScreenState();
}

class _DevelopersScreenState extends State<DevelopersScreen> {
  final Set<int> _selectedIds = {};

  Future<String?> _askDelete(int count) {
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Удаление разработчиков'),
        content: Text(
          'Выбрано разработчиков: $count.\n'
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

  Future<void> _deleteSelected(DeveloperProvider provider) async {
    if (_selectedIds.isEmpty) return;

    final action = await _askDelete(_selectedIds.length);
    if (!mounted || action == null) return;

    final ids = _selectedIds.toList();

    if (action == 'soft') {
      provider.deleteSelectedDevelopers(ids);
    } else {
      for (final id in ids) {
        provider.permanentlyDeleteDeveloper(id);
      }
    }

    setState(_selectedIds.clear);
  }

  Future<void> _deleteOne(
    DeveloperProvider provider,
    Developer developer,
  ) async {
    final action = await _askDelete(1);
    if (!mounted || action == null) return;

    if (action == 'soft') {
      provider.deleteDeveloper(developer.id);
    } else {
      provider.permanentlyDeleteDeveloper(developer.id);
    }

    setState(() => _selectedIds.remove(developer.id));
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<DeveloperProvider>();
    final page = provider.currentPageData;
    final developers = page.content;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 600;

        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Каталог разработчиков',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 16),

              _DeveloperSearchField(
                initialValue: provider.searchQuery,
                onChanged: provider.setSearch,
              ),

              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Показывать удалённых разработчиков'),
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
                    label: const Text('Удалить выбранных'),
                  ),
                  const Spacer(),
                  Text('Всего: ${page.totalElements}'),
                ],
              ),

              const SizedBox(height: 12),
              Expanded(
                child: developers.isEmpty
                    ? const Center(
                        child: Text('Разработчики не найдены'),
                      )
                    : isMobile
                        ? ListView.builder(
                            itemCount: developers.length,
                            itemBuilder: (context, index) {
                              final developer = developers[index];

                              return _DeveloperListCard(
                                developer: developer,
                                selected: _selectedIds.contains(
                                  developer.id,
                                ),
                                showDeleted: provider.showDeleted,
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedIds.add(developer.id);
                                    } else {
                                      _selectedIds.remove(developer.id);
                                    }
                                  });
                                },
                                onTap: () {
                                  context.go(
                                    '/developers/${developer.id}',
                                  );
                                },
                                onRestore: () {
                                  provider.restoreDeveloper(developer.id);
                                },
                                onDelete: () {
                                  _deleteOne(provider, developer);
                                },
                              );
                            },
                          )
                        : EntityTable<Developer>(
                            items: developers,
                            getId: (developer) => developer.id,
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
                            onRowTap: (developer) {
                              context.go(
                                '/developers/${developer.id}',
                              );
                            },
                            columns: [
                              EntityTableColumn<Developer>(
                                title: 'Имя',
                                sortField: 'name',
                                builder: (developer) =>
                                    Text(developer.name),
                              ),
                              EntityTableColumn<Developer>(
                                title: 'Страна',
                                sortField: 'country',
                                builder: (developer) =>
                                    Text(developer.country),
                              ),
                              EntityTableColumn<Developer>(
                                title: 'Год основания',
                                sortField: 'year',
                                numeric: true,
                                builder: (developer) =>
                                    Text('${developer.foundedYear}'),
                              ),
                              EntityTableColumn<Developer>(
                                title: 'Сайт',
                                builder: (developer) => Text(
                                  developer.website,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            actionsBuilder: (developer) {
                              if (provider.showDeleted) {
                                return Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      tooltip: 'Восстановить',
                                      icon: const Icon(Icons.restore),
                                      onPressed: () {
                                        provider.restoreDeveloper(
                                          developer.id,
                                        );
                                      },
                                    ),
                                    IconButton(
                                      tooltip: 'Удалить навсегда',
                                      icon: const Icon(
                                        Icons.delete_forever,
                                      ),
                                      onPressed: () {
                                        _deleteOne(provider, developer);
                                      },
                                    ),
                                  ],
                                );
                              }

                              return IconButton(
                                tooltip: 'Удалить',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () {
                                  _deleteOne(provider, developer);
                                },
                              );
                            },
                          ),
              ),

              const SizedBox(height: 12),
              _DeveloperPageControls(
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

class _DeveloperListCard extends StatelessWidget {
  final Developer developer;
  final bool selected;
  final bool showDeleted;
  final ValueChanged<bool> onSelected;
  final VoidCallback onTap;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  const _DeveloperListCard({
    required this.developer,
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
        title: Text(developer.name),
        subtitle: Text(
          '${developer.country} • Основана в ${developer.foundedYear}\n'
          '${developer.website}',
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

class _DeveloperSearchField extends StatefulWidget {
  final String initialValue;
  final ValueChanged<String> onChanged;

  const _DeveloperSearchField({
    required this.initialValue,
    required this.onChanged,
  });

  @override
  State<_DeveloperSearchField> createState() =>
      _DeveloperSearchFieldState();
}

class _DeveloperSearchFieldState extends State<_DeveloperSearchField> {
  late final TextEditingController _controller;
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void didUpdateWidget(covariant _DeveloperSearchField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.initialValue != widget.initialValue &&
        _controller.text != widget.initialValue) {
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
      decoration: const InputDecoration(
        hintText: 'Поиск по имени или стране...',
        prefixIcon: Icon(Icons.search),
        border: OutlineInputBorder(),
      ),
    );
  }
}

class _DeveloperPageControls extends StatelessWidget {
  final AppPage<Developer> page;
  final int pageSize;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  const _DeveloperPageControls({
    required this.page,
    required this.pageSize,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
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
          onPressed: page.hasNext
              ? () => onPageChanged(page.totalPages - 1)
              : null,
          icon: const Icon(Icons.last_page),
        ),
        Text('Всего записей: ${page.totalElements}'),
      ],
    );
  }
}