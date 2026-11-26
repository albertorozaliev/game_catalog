
class Game {
  final int id;
  final String title;
  final String genre;
  final String platform;
  final int releaseYear;
  final int developerId;
  final double price;
  final double rating;
  final DateTime? deletedAt;

  Game({
    required this.id,
    required this.title,
    required this.genre,
    required this.platform,
    required this.releaseYear,
    required this.developerId,
    required this.price,
    required this.rating,
    this.deletedAt,
  });

  Game copyWith({
    int? id,
    String? title,
    String? genre,
    String? platform,
    int? releaseYear,
    int? developerId,
    double? price,
    double? rating,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Game(
      id: id ?? this.id,
      title: title ?? this.title,
      genre: genre ?? this.genre,
      platform: platform ?? this.platform,
      releaseYear: releaseYear ?? this.releaseYear,
      developerId: developerId ?? this.developerId,
      price: price ?? this.price,
      rating: rating ?? this.rating,
      deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
    );
  }
}
