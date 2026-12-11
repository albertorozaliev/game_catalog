import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../network/api_client.dart';
import '../network/app_exception.dart';
import '../export/admin_report.dart';
import '../export/admin_pdf.dart' deferred as pdf_export;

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
  final Future<void> Function(AdminReport)? exportReport;
  const AdminScreen({super.key, this.stats = false, this.exportReport});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  Object? data;
  String? error;
  bool loading = true;
  bool exporting = false;
  bool changingRole = false;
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
    final client = context.read<ApiClient>();
    try {
      final result = await client.request(
        'GET',
        widget.stats
            ? '/api/collections/statistics/records/catalogstats001'
            : '/api/collections/users/records',
      );
      Object nextData;
      if (widget.stats) {
        nextData = {
          for (final key in statisticLabels.keys)
            if ((result.data as Map).containsKey(key)) key: result.data[key],
        };
      } else {
        final users = List<dynamic>.from(result.data['items'] as List);
        final pages = result.data['totalPages'] as int? ?? 1;
        for (var page = 2; page <= pages; page++) {
          final next = await client.request(
            'GET',
            '/api/collections/users/records',
            query: {'page': page},
          );
          users.addAll(next.data['items'] as List);
        }
        nextData = users;
      }
      if (mounted) {
        setState(() {
          data = nextData;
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
    if (changingRole) return;
    setState(() => changingRole = true);
    try {
      await context.read<ApiClient>().request(
        'PATCH',
        '/api/collections/users/records/${user['id']}',
        data: {'role': role},
      );
      await load();
    } on AppException catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    } finally {
      if (mounted) setState(() => changingRole = false);
    }
  }

  Future<void> exportPdf() async {
    if (loading || data == null || error != null || exporting || changingRole) {
      return;
    }
    final report = widget.stats
        ? AdminReport.statistics(data as Map)
        : AdminReport.roles(data as List);
    setState(() => exporting = true);
    try {
      if (widget.exportReport case final exporter?) {
        await exporter(report);
      } else {
        await pdf_export.loadLibrary();
        await pdf_export.exportAdminReport(report);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Не удалось создать PDF. Проверьте соединение и повторите экспорт.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.stats ? 'Статистика' : 'Пользователи и роли'),
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(56),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: FilledButton.icon(
              key: const ValueKey('export-pdf'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(double.infinity, 44),
              ),
              onPressed: loading || error != null || exporting || changingRole
                  ? null
                  : exportPdf,
              icon: exporting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.picture_as_pdf_outlined),
              label: Text(exporting ? 'Создаём PDF…' : 'Экспорт в PDF'),
            ),
          ),
        ),
      ),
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
                ListTile(
                  title: Text(
                    '${statisticLabels[entry.key] ?? entry.key}: ${reportValue(entry.value)}',
                  ),
                ),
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
                          onChanged: changingRole
                              ? null
                              : (role) {
                                  if (role != null) {
                                    changeRole(user as Map, role);
                                  }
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
