import 'package:flutter/material.dart';
import '../models/developer.dart';
import '../models/genre.dart';
import '../models/publisher.dart';
import '../repositories/catalog_repository.dart';
import '../state/catalog_provider.dart';
import '../utils/validators.dart';

enum CatalogFieldType { text, number, decimal, date, select, multi, group }

class CatalogFieldSpec {
  final String key;
  final String label;
  final CatalogFieldType type;
  final FieldValidator? validator;
  final CatalogKind? relation;
  final int maxLines;
  const CatalogFieldSpec(
    this.key,
    this.label,
    this.type, {
    this.validator,
    this.relation,
    this.maxLines = 1,
  });
}

List<CatalogFieldSpec> fieldsFor(CatalogKind kind) => switch (kind) {
  CatalogKind.games => [
    CatalogFieldSpec(
      'title',
      'Название игры',
      CatalogFieldType.text,
      validator: Validators.text('название игры', max: 160),
    ),
    CatalogFieldSpec(
      'sku',
      'Артикул SKU',
      CatalogFieldType.text,
      validator: Validators.text('артикул SKU', max: 40),
    ),
    CatalogFieldSpec(
      'description',
      'Описание',
      CatalogFieldType.text,
      validator: Validators.text('описание', min: 5, max: 1000),
      maxLines: 3,
    ),
    CatalogFieldSpec(
      'platform',
      'Платформа',
      CatalogFieldType.text,
      validator: Validators.text('платформу', max: 40),
    ),
    CatalogFieldSpec(
      'releaseYear',
      'Год выпуска',
      CatalogFieldType.number,
      validator: Validators.integer(
        'год выпуска',
        min: 1970,
        max: DateTime.now().year + 2,
      ),
    ),
    CatalogFieldSpec(
      'price',
      'Цена',
      CatalogFieldType.decimal,
      validator: Validators.decimal('цена', min: 0),
    ),
    CatalogFieldSpec(
      'rating',
      'Рейтинг (0–10)',
      CatalogFieldType.decimal,
      validator: Validators.decimal('рейтинг', min: 0, max: 10),
    ),
    CatalogFieldSpec(
      'ageRating',
      'Возрастное ограничение',
      CatalogFieldType.number,
      validator: Validators.integer('возрастное ограничение', min: 0, max: 18),
    ),
    const CatalogFieldSpec(
      'publisherId',
      'Издатель',
      CatalogFieldType.select,
      relation: CatalogKind.publishers,
    ),
    const CatalogFieldSpec(
      'developerIds',
      'Разработчики',
      CatalogFieldType.multi,
      relation: CatalogKind.developers,
    ),
    const CatalogFieldSpec(
      'genreIds',
      'Жанры',
      CatalogFieldType.multi,
      relation: CatalogKind.genres,
    ),
    CatalogFieldSpec(
      'imageUrl',
      'Ссылка на изображение',
      CatalogFieldType.text,
      validator: Validators.url(optional: true),
    ),
    CatalogFieldSpec(
      'copiesTotal',
      'Всего копий',
      CatalogFieldType.number,
      validator: Validators.integer('всего копий', min: 1, max: 1000000),
    ),
    CatalogFieldSpec(
      'copiesAvailable',
      'Доступно копий',
      CatalogFieldType.number,
      validator: Validators.integer('доступно копий', min: 0, max: 1000000),
    ),
  ],
  CatalogKind.developers => [
    CatalogFieldSpec(
      'name',
      'Название студии',
      CatalogFieldType.text,
      validator: Validators.text('название студии', max: 160),
    ),
    CatalogFieldSpec(
      'country',
      'Страна',
      CatalogFieldType.text,
      validator: Validators.text('страну', max: 80),
    ),
    CatalogFieldSpec(
      'foundedYear',
      'Год основания',
      CatalogFieldType.number,
      validator: Validators.integer(
        'год основания',
        min: 1800,
        max: DateTime.now().year,
      ),
    ),
    CatalogFieldSpec(
      'description',
      'Описание',
      CatalogFieldType.text,
      validator: Validators.text('описание', min: 2, max: 1000),
      maxLines: 3,
    ),
    CatalogFieldSpec(
      'website',
      'Сайт',
      CatalogFieldType.text,
      validator: Validators.url(),
    ),
  ],
  CatalogKind.genres => [
    CatalogFieldSpec(
      'name',
      'Название жанра',
      CatalogFieldType.text,
      validator: Validators.text('название жанра', max: 80),
    ),
    CatalogFieldSpec(
      'description',
      'Описание',
      CatalogFieldType.text,
      validator: Validators.text('описание', min: 2, max: 500),
      maxLines: 3,
    ),
  ],
  CatalogKind.publishers => [
    CatalogFieldSpec(
      'name',
      'Название издателя',
      CatalogFieldType.text,
      validator: Validators.text('название издателя', max: 160),
    ),
    CatalogFieldSpec(
      'country',
      'Страна',
      CatalogFieldType.text,
      validator: Validators.text('страну', max: 80),
    ),
    CatalogFieldSpec(
      'foundedYear',
      'Год основания',
      CatalogFieldType.number,
      validator: Validators.integer(
        'год основания',
        min: 1800,
        max: DateTime.now().year,
      ),
    ),
    const CatalogFieldSpec(
      'email',
      'Электронная почта',
      CatalogFieldType.text,
      validator: Validators.email,
    ),
    CatalogFieldSpec(
      'website',
      'Сайт',
      CatalogFieldType.text,
      validator: Validators.url(),
    ),
    const CatalogFieldSpec(
      'developerIds',
      'Студии-партнёры',
      CatalogFieldType.multi,
      relation: CatalogKind.developers,
    ),
  ],
  CatalogKind.players => [
    CatalogFieldSpec(
      'fullName',
      'Имя игрока',
      CatalogFieldType.text,
      validator: Validators.text('имя игрока', max: 160),
    ),
    CatalogFieldSpec(
      'username',
      'Никнейм',
      CatalogFieldType.text,
      validator: Validators.text('никнейм', max: 40),
    ),
    const CatalogFieldSpec(
      'email',
      'Электронная почта',
      CatalogFieldType.text,
      validator: Validators.email,
    ),
    const CatalogFieldSpec('profile', 'Профиль игрока', CatalogFieldType.group),
    CatalogFieldSpec(
      'country',
      'Страна',
      CatalogFieldType.text,
      validator: Validators.text('страну', max: 80),
    ),
    CatalogFieldSpec(
      'favoritePlatform',
      'Любимая платформа',
      CatalogFieldType.text,
      validator: Validators.text('любимую платформу', max: 40),
    ),
    const CatalogFieldSpec(
      'registrationDate',
      'Дата регистрации (ГГГГ-ММ-ДД)',
      CatalogFieldType.date,
      validator: Validators.date,
    ),
    CatalogFieldSpec(
      'bio',
      'О себе',
      CatalogFieldType.text,
      validator: Validators.text('информацию о себе', min: 2, max: 500),
      maxLines: 3,
    ),
  ],
};

class CatalogMultiSelect extends StatelessWidget {
  final String label;
  final List<Object> options;
  final List<String> selected;
  final ValueChanged<List<String>> onChanged;
  final String? externalError;
  final String? emptyMessage;
  final Key? fieldKey;
  const CatalogMultiSelect({
    super.key,
    required this.label,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.externalError,
    this.emptyMessage,
    this.fieldKey,
  });
  @override
  Widget build(BuildContext context) => FormField<List<String>>(
    key: fieldKey,
    initialValue: List<String>.of(selected),
    validator: (value) => value == null || value.isEmpty
        ? 'Выберите хотя бы одного: ${label.toLowerCase()}'
        : null,
    builder: (field) => InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        errorText: externalError ?? field.errorText,
      ),
      child: options.isEmpty
          ? Text(emptyMessage ?? 'Нет доступных записей')
          : Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final option in options)
                  FilterChip(
                    label: Text(recordTitle(option)),
                    selected: (field.value ?? []).contains(recordId(option)),
                    onSelected: (enabled) {
                      final next = List<String>.of(field.value ?? []);
                      if (enabled) {
                        next.add(recordId(option));
                      } else {
                        next.remove(recordId(option));
                      }
                      field.didChange(next);
                      onChanged(next);
                    },
                  ),
              ],
            ),
    ),
  );
}

List<Object> relationOptions(
  CatalogFieldSpec field,
  CatalogProvider provider,
  String publisherId,
) {
  final all = provider.active(field.relation!);
  if (field.key != 'developerIds' ||
      field.relation != CatalogKind.developers ||
      publisherId.isEmpty) {
    return all;
  }
  final publisher =
      provider.byId(CatalogKind.publishers, publisherId) as Publisher?;
  if (publisher == null) return [];
  return all
      .where((item) => publisher.developerIds.contains(recordId(item)))
      .toList();
}

String relationSummary(Object record, CatalogProvider provider) =>
    switch (record) {
      Developer value => '${value.country} • ${value.foundedYear}',
      Genre value => value.description,
      Publisher value => '${value.country} • ${value.foundedYear}',
      _ => '',
    };
