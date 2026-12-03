import 'package:flutter/material.dart';

Future<bool> confirmPermanentDelete(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Удалить навсегда?'),
        content: Text(
          'Запись «$title» будет удалена без возможности восстановления.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Удалить навсегда'),
          ),
        ],
      ),
    ) ??
    false;
