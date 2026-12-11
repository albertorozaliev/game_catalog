import 'json_helpers.dart';

class Publisher {
  final String id;
  final String name;
  final String country;
  final int foundedYear;
  final String email;
  final String website;
  final List<String> developerIds;
  final DateTime? deletedAt;
  Publisher({
    required this.id,
    required this.name,
    required this.country,
    required this.foundedYear,
    required this.email,
    required this.website,
    required this.developerIds,
    this.deletedAt,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'country': country,
    'foundedYear': foundedYear,
    'email': email,
    'website': website,
    'developerIds': developerIds,
    'deletedAt': deletedAt?.toIso8601String(),
  };
  factory Publisher.fromJson(Map<String, dynamic> json) => Publisher(
    id: jsonId(json['id']),
    name: jsonString(json['name']),
    country: jsonString(json['country']),
    foundedYear: jsonInt(json['foundedYear']),
    email: jsonString(json['email']),
    website: jsonString(json['website']),
    developerIds: jsonIds(json['developerIds']),
    deletedAt: jsonDate(json['deletedAt']),
  );
}
