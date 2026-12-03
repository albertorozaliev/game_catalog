import 'json_helpers.dart';

class Genre {
  final int id;
  final String name;
  final String description;
  final DateTime? deletedAt;
  Genre({
    required this.id,
    required this.name,
    required this.description,
    this.deletedAt,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'deletedAt': deletedAt?.toIso8601String(),
  };
  factory Genre.fromJson(Map<String, dynamic> json) => Genre(
    id: jsonInt(json['id']),
    name: jsonString(json['name']),
    description: jsonString(json['description']),
    deletedAt: jsonDate(json['deletedAt']),
  );
}
