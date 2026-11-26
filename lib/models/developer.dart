
class Developer {
  final int id;
  final String name;
  final String country;
  final int foundedYear;
  final String website;
  final DateTime? deletedAt;

  Developer({
    required this.id,
    required this.name,
    required this.country,
    required this.foundedYear,
    required this.website,
    this.deletedAt,
  });

  Developer copyWith({
    int? id,
    String? name,
    String? country,
    int? foundedYear,
    String? website,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Developer(
      id: id ?? this.id,
      name: name ?? this.name,
      country: country ?? this.country,
      foundedYear: foundedYear ?? this.foundedYear,
      website: website ?? this.website,
      deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
    );
  }
}
