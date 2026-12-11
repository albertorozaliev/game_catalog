import 'json_helpers.dart';

class Developer {
  final String id;
  final String name;
  final String country;
  final int foundedYear;
  final String website;
  final String description;
  final DateTime? deletedAt;

  Developer({
    required this.id,
    required this.name,
    required this.country,
    required this.foundedYear,
    required this.website,
    this.description = '',
    this.deletedAt,
  });

  Developer copyWith({
    String? id,
    String? name,
    String? country,
    int? foundedYear,
    String? website,
    String? description,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) => Developer(
    id: id ?? this.id,
    name: name ?? this.name,
    country: country ?? this.country,
    foundedYear: foundedYear ?? this.foundedYear,
    website: website ?? this.website,
    description: description ?? this.description,
    deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'country': country,
    'foundedYear': foundedYear,
    'website': website,
    'description': description,
    'deletedAt': deletedAt?.toIso8601String(),
  };

  factory Developer.fromJson(Map<String, dynamic> json) => Developer(
    id: jsonId(json['id']),
    name: jsonString(json['name']),
    country: jsonString(json['country']),
    foundedYear: jsonInt(json['foundedYear']),
    website: jsonString(json['website']),
    description: jsonString(json['description']),
    deletedAt: jsonDate(json['deletedAt']),
  );
}
