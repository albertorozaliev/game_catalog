import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../network/api_client.dart';
import '../network/app_exception.dart';

class DeniedScreen extends StatelessWidget {
  const DeniedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Доступ запрещён')),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('У вас нет прав для открытия этого адреса.'),
          TextButton(
            onPressed: () => context.go('/games'),
            child: const Text('На главный экран'),
          ),
        ],
      ),
    ),
  );
}

class WorkerScreen extends StatelessWidget {
  const WorkerScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Рабочее место')),
    body: ListView(
      children: [
        ListTile(
          title: const Text('Управление играми'),
          onTap: () => context.go('/games'),
        ),
        ListTile(
          title: const Text('Управление разработчиками'),
          onTap: () => context.go('/developers'),
        ),
        ListTile(
          title: const Text('Работа с игроками'),
          onTap: () => context.go('/players'),
        ),
      ],
    ),
  );
}

class AdminScreen extends StatefulWidget {
  final bool stats;
  const AdminScreen({super.key, this.stats = false});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Object? data;
  String? error;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await context.read<ApiClient>().request(
        'GET',
        widget.stats ? '/api/stats' : '/api/auth/users',
      );
      if (mounted) {
        setState(() {
          data = result.data;
          error = null;
          loading = false;
        });
      }
    } on AppException catch (failure) {
      if (mounted) {
        setState(() {
          error = failure.message;
          loading = false;
        });
      }
    }
  }

  Future<void> changeRole(Map user, String role) async {
    try {
      await context.read<ApiClient>().request(
        'PATCH',
        '/api/auth/users/${user['id']}/role',
        data: {'role': role},
      );
      await load();
    } on AppException catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.stats ? 'Статистика' : 'Пользователи и роли'),
    ),
    body: loading
        ? const Center(child: CircularProgressIndicator())
        : error != null
        ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(error!, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: load,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Повторить'),
                  ),
                ],
              ),
            ),
          )
        : widget.stats
        ? ListView(
            children: [
              for (final entry in (data as Map).entries)
                ListTile(title: Text('${entry.key}: ${entry.value}')),
            ],
          )
        : ListView(
            children: [
              for (final user in data as List)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text('${user['name']} (${user['email']})'),
                        DropdownButton<String>(
                          isExpanded: true,
                          value: user['role'] as String,
                          items: const [
                            DropdownMenuItem(
                              value: 'user',
                              child: Text('Пользователь'),
                            ),
                            DropdownMenuItem(
                              value: 'worker',
                              child: Text('Работник'),
                            ),
                            DropdownMenuItem(
                              value: 'admin',
                              child: Text('Администратор'),
                            ),
                          ],
                          onChanged: (role) {
                            if (role != null) changeRole(user as Map, role);
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );
}
