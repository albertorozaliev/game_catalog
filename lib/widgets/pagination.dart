
import 'package:flutter/material.dart';
import '../models/page.dart';

class Pagination<T> extends StatelessWidget {
  final AppPage<T> page;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int> onPageSizeChanged;

  const Pagination({
    super.key,
    required this.page,
    required this.onPageChanged,
    required this.onPageSizeChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          'Записей: ${page.totalElements}',
        ),
        const SizedBox(width: 8),
        const Text('На странице:'),
        DropdownButton<int>(
          value: page.pageSize,
          items: [10, 25, 50].map((size) {
            return DropdownMenuItem(
              value: size,
              child: Text('$size'),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              onPageSizeChanged(value);
            }
          },
        ),
        IconButton(
          tooltip: 'Первая страница',
          onPressed: page.hasPrevious
              ? () => onPageChanged(0)
              : null,
          icon: const Icon(Icons.first_page),
        ),
        IconButton(
          tooltip: 'Предыдущая страница',
          onPressed: page.hasPrevious
              ? () => onPageChanged(page.currentPage - 1)
              : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          'Страница ${page.currentPage + 1} из ${page.totalPages}',
        ),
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
      ],
    );
  }
}
