
import 'package:flutter/material.dart';

class EntityTableColumn<T> {
  final String title;
  final String? sortField;
  final Widget Function(T item) builder;
  final bool numeric;

  const EntityTableColumn({
    required this.title,
    required this.builder,
    this.sortField,
    this.numeric = false,
  });
}

class EntityTable<T> extends StatelessWidget {
  final List<T> items;
  final List<EntityTableColumn<T>> columns;
  final int Function(T item) getId;

  final Set<int> selectedIds;
  final ValueChanged<Set<int>> onSelectionChanged;

  final String sortField;
  final bool ascending;
  final ValueChanged<String> onSort;

  final Widget Function(T item)? actionsBuilder;
  final ValueChanged<T>? onRowTap;

  const EntityTable({
    super.key,
    required this.items,
    required this.columns,
    required this.getId,
    required this.selectedIds,
    required this.onSelectionChanged,
    required this.sortField,
    required this.ascending,
    required this.onSort,
    this.actionsBuilder,
    this.onRowTap,
  });

  void _toggleItem(T item, bool selected) {
    final updated = Set<int>.from(selectedIds);
    final id = getId(item);

    if (selected) {
      updated.add(id);
    } else {
      updated.remove(id);
    }

    onSelectionChanged(updated);
  }

  void _toggleAll(bool selected) {
    final updated = Set<int>.from(selectedIds);

    for (final item in items) {
      final id = getId(item);

      if (selected) {
        updated.add(id);
      } else {
        updated.remove(id);
      }
    }

    onSelectionChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final allSelected = items.isNotEmpty &&
        items.every((item) => selectedIds.contains(getId(item)));

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false,
        columns: [
          DataColumn(
            label: Checkbox(
              value: allSelected,
              tristate: true,
              onChanged: (value) {
                _toggleAll(value == true);
              },
            ),
          ),
          ...columns.map((column) {
            final isActive = column.sortField == sortField;

            return DataColumn(
              numeric: column.numeric,
              label: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(column.title),
                  if (isActive)
                    Icon(
                      ascending
                          ? Icons.arrow_upward
                          : Icons.arrow_downward,
                      size: 16,
                    ),
                ],
              ),
              onSort: column.sortField == null
                  ? null
                  : (_, __) => onSort(column.sortField!),
            );
          }),
          if (actionsBuilder != null)
            const DataColumn(label: Text('Действия')),
        ],
        sortColumnIndex: null,
        rows: items.map((item) {
          final id = getId(item);
          final selected = selectedIds.contains(id);

          return DataRow(
            selected: selected,
            cells: [
              DataCell(
                Checkbox(
                  value: selected,
                  onChanged: (value) {
                    _toggleItem(item, value == true);
                  },
                ),
              ),
              ...columns.map((column) {
                return DataCell(
                  column.builder(item),
                  onTap: onRowTap == null
                      ? null
                      : () => onRowTap!(item),
                );
              }),
              if (actionsBuilder != null)
                DataCell(actionsBuilder!(item)),
            ],
          );
        }).toList(),
      ),
    );
  }
}
