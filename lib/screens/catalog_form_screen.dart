import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../models/json_helpers.dart';
import '../models/genre.dart';
import '../models/player.dart';
import '../models/publisher.dart';
import '../network/app_exception.dart';
import '../repositories/catalog_repository.dart';
import '../state/catalog_provider.dart';
import '../state/form_navigation_guard.dart';
import '../widgets/catalog_form_fields.dart';

class CatalogFormScreen extends StatefulWidget {
  final CatalogKind kind;
  final String? id;
  const CatalogFormScreen({super.key, required this.kind, this.id});
  @override
  State<CatalogFormScreen> createState() => _CatalogFormScreenState();
}

class _CatalogFormScreenState extends State<CatalogFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _values = <String, dynamic>{};
  final _controllers = <String, TextEditingController>{};
  final _errors = <String, String>{};
  Object? _original;
  bool _dirty = false;
  bool _saving = false;
  bool _allowPop = false;
  bool _loading = true;
  AppException? _loadError;
  int _publisherRevision = 0;
  late final FormNavigationGuard _guard;
  late final Future<bool> Function() _guardCallback;

  @override
  void initState() {
    super.initState();
    _guard = context.read<FormNavigationGuard>();
    _guardCallback = _confirmExit;
    _guard.confirmLeave = _guardCallback;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadData();
    });
  }

  Future<void> _loadData() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    final provider = context.read<CatalogProvider>();
    try {
      await provider.loadReferences();
      if (widget.id != null) {
        _original = await provider.fetchOne(widget.kind, widget.id!);
      }
      if (!mounted) return;
      _prepareValues();
      setState(() => _loading = false);
    } on AppException catch (failure) {
      if (mounted) {
        setState(() {
          _loadError = failure;
          _loading = false;
        });
      }
    }
  }

  void _prepareValues() {
    _values.clear();
    if (_original != null) _values.addAll(recordJson(_original!));
    if (widget.kind == CatalogKind.players && _values['profile'] is Map) {
      _values.addAll(jsonObject(_values['profile']));
      final registration = _values['registrationDate']?.toString() ?? '';
      if (registration.length >= 10) {
        _values['registrationDate'] = registration.substring(0, 10);
      }
    }
    if (widget.kind == CatalogKind.games && _original == null) {
      _values['price'] = '0';
      _values['rating'] = '0';
      _values['ageRating'] = '0';
      _values['copiesTotal'] = '1';
      _values['copiesAvailable'] = '1';
    }
    if (widget.kind == CatalogKind.players && _original == null) {
      _values['registrationDate'] = DateTime.now().toIso8601String().substring(
        0,
        10,
      );
    }
    for (final field in fieldsFor(widget.kind)) {
      if (![
        CatalogFieldType.select,
        CatalogFieldType.multi,
        CatalogFieldType.group,
      ].contains(field.type)) {
        _controllers[field.key] = TextEditingController(
          text: _values[field.key]?.toString() ?? '',
        );
      }
    }
  }

  @override
  void dispose() {
    if (_guard.confirmLeave == _guardCallback) _guard.confirmLeave = null;
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<bool> _confirmExit() async {
    if (!_dirty || _allowPop) return true;
    return await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
            title: const Text('Несохранённые изменения'),
            content: const Text(
              'У вас есть несохранённые изменения. '
              'Вы действительно хотите покинуть страницу?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog, false),
                child: const Text('Остаться'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: const Text('Выйти без сохранения'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _attemptLeave() async {
    if (!await _confirmExit() || !mounted) return;
    setState(() {
      _allowPop = true;
      _dirty = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.go('/${widget.kind.path}');
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    _errors.clear();
    final valid = _formKey.currentState?.validate() ?? false;
    if (widget.kind == CatalogKind.games) {
      final total = int.tryParse(_controllers['copiesTotal']?.text ?? '');
      final available = int.tryParse(
        _controllers['copiesAvailable']?.text ?? '',
      );
      if (total != null && available != null && available > total) {
        _errors['copiesAvailable'] =
            'Количество доступных копий превышает общее количество';
      }
    }
    if (!valid || _errors.isNotEmpty) {
      setState(() {});
      return;
    }
    final provider = context.read<CatalogProvider>();
    final id = widget.id ?? '';
    final json = <String, dynamic>{
      ..._values,
      'id': id,
      'deletedAt': _original == null
          ? null
          : recordDeletedAt(_original!)?.toIso8601String(),
    };
    if (widget.kind == CatalogKind.games) {
      final developerIds = jsonIds(_values['developerIds']);
      final genreIds = jsonIds(_values['genreIds']);
      json['developerId'] = developerIds.first;
      json['genre'] =
          (provider.byId(CatalogKind.genres, genreIds.first) as Genre?)?.name ??
          '';
      json['price'] = _values['price'].toString().replaceAll(',', '.');
      json['rating'] = _values['rating'].toString().replaceAll(',', '.');
      json['sku'] = _values['sku'].toString().trim();
    }
    if (widget.kind == CatalogKind.players) {
      json['email'] = (_values['email'] as String).trim().toLowerCase();
      json['profile'] = {
        'id': _original is Player ? (_original as Player).profile.id : id,
        'playerId': id,
        'country': _values['country'],
        'favoritePlatform': _values['favoritePlatform'],
        'registrationDate': _values['registrationDate'],
        'bio': _values['bio'],
      };
    }
    final record = decodeRecord(widget.kind, json);
    setState(() => _saving = true);
    try {
      final outcome = await provider.put(
        widget.kind,
        record,
        create: widget.id == null,
      );
      if (!mounted) return;
      if (outcome.errors.isNotEmpty) {
        setState(() => _errors.addAll(outcome.errors));
        return;
      }
      _dirty = false;
      _allowPop = true;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Запись сохранена на сервере')),
      );
      context.go('/${widget.kind.path}/${recordId(outcome.record!)}');
    } on AppException catch (failure) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure.message)));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CatalogProvider>();
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_loadError != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.kind.singular)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_loadError!.message, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loadData,
                child: const Text('Повторить'),
              ),
            ],
          ),
        ),
      );
    }
    if (widget.id != null && _original == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Запись не найдена')),
        body: const Center(child: Text('Запись не найдена')),
      );
    }
    final fields = fieldsFor(widget.kind);
    return PopScope(
      canPop: _allowPop || !_dirty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _attemptLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Назад',
            icon: const Icon(Icons.arrow_back),
            onPressed: _attemptLeave,
          ),
          title: Text(
            widget.id == null
                ? 'Создать: ${widget.kind.singular}'
                : 'Изменить: ${widget.kind.singular}',
          ),
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.kind == CatalogKind.players) ...[
                      for (final field in fields.take(3))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _buildField(field, provider),
                        ),
                      Card(
                        color: Theme.of(
                          context,
                        ).colorScheme.surfaceContainerLow,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Профиль игрока',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 16),
                              for (final field in fields.skip(4))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 16),
                                  child: _buildField(field, provider),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else
                      for (final field in fields)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _buildField(field, provider),
                        ),
                    Wrap(
                      spacing: 12,
                      children: [
                        FilledButton.icon(
                          onPressed: _saving ? null : _save,
                          icon: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.save),
                          label: Text(_saving ? 'Сохранение...' : 'Сохранить'),
                        ),
                        OutlinedButton(
                          onPressed: _saving ? null : _attemptLeave,
                          child: const Text('Отмена'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(CatalogFieldSpec field, CatalogProvider provider) {
    if (field.type == CatalogFieldType.group) {
      return Card(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            field.label,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
      );
    }
    if (field.type == CatalogFieldType.select) {
      final options = provider.active(field.relation!);
      final selected = jsonId(_values[field.key]);
      return DropdownButtonFormField<String>(
        isExpanded: true,
        key: ValueKey('${field.key}-$selected'),
        initialValue: options.any((item) => recordId(item) == selected)
            ? selected
            : null,
        decoration: InputDecoration(
          labelText: field.label,
          border: const OutlineInputBorder(),
          errorText: _errors[field.key],
        ),
        items: options
            .map(
              (item) => DropdownMenuItem<String>(
                value: recordId(item),
                child: Text(recordTitle(item)),
              ),
            )
            .toList(),
        validator: (value) => value == null ? 'Выберите издателя' : null,
        onChanged: (value) {
          final previous = jsonIds(_values['developerIds']);
          setState(() {
            _values[field.key] = value;
            _dirty = true;
            _errors.remove(field.key);
            if (widget.kind == CatalogKind.games) {
              final publisher =
                  provider.byId(CatalogKind.publishers, value ?? '')
                      as Publisher?;
              _values['developerIds'] = previous
                  .where((id) => publisher?.developerIds.contains(id) ?? false)
                  .toList();
              _publisherRevision++;
              _errors.remove('developerIds');
            }
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _formKey.currentState?.validate();
          });
        },
      );
    }
    if (field.type == CatalogFieldType.multi) {
      final publisherId = jsonId(_values['publisherId']);
      final options = relationOptions(field, provider, publisherId);
      return CatalogMultiSelect(
        fieldKey: ValueKey(
          '${field.key}-${field.key == 'developerIds' ? _publisherRevision : 0}',
        ),
        label: field.label,
        options: options,
        selected: jsonIds(_values[field.key]),
        externalError: _errors[field.key],
        emptyMessage:
            field.key == 'developerIds' && widget.kind == CatalogKind.games
            ? publisherId.isEmpty
                  ? 'Сначала выберите издателя'
                  : 'У этого издателя нет связанных разработчиков'
            : null,
        onChanged: (value) => setState(() {
          _values[field.key] = value;
          _dirty = true;
          _errors.remove(field.key);
        }),
      );
    }
    return TextFormField(
      controller: _controllers[field.key],
      maxLines: field.maxLines,
      keyboardType: switch (field.type) {
        CatalogFieldType.number => TextInputType.number,
        CatalogFieldType.decimal => const TextInputType.numberWithOptions(
          decimal: true,
        ),
        _ =>
          field.key == 'email'
              ? TextInputType.emailAddress
              : TextInputType.text,
      },
      decoration: InputDecoration(
        labelText: field.label,
        border: const OutlineInputBorder(),
        errorText: _errors[field.key],
      ),
      validator: field.validator,
      onChanged: (value) {
        setState(() {
          _values[field.key] = value;
          _dirty = true;
          _errors.remove(field.key);
        });
      },
    );
  }
}
