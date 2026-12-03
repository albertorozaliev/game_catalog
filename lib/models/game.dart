import 'json_helpers.dart';

class Game {
  final int id;
  final String title;
  final String genre;
  final String platform;
  final int releaseYear;
  final int developerId;
  final double price;
  final double rating;
  final String sku;
  final String description;
  final int ageRating;
  final int publisherId;
  final List<int> developerIds;
  final List<int> genreIds;
  final String imageUrl;
  final int copiesTotal;
  final int copiesAvailable;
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
    this.sku = '',
    this.description = '',
    this.ageRating = 0,
    this.publisherId = 0,
    this.developerIds = const [],
    this.genreIds = const [],
    this.imageUrl = '',
    this.copiesTotal = 1,
    this.copiesAvailable = 1,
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
    String? sku,
    String? description,
    int? ageRating,
    int? publisherId,
    List<int>? developerIds,
    List<int>? genreIds,
    String? imageUrl,
    int? copiesTotal,
    int? copiesAvailable,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) => Game(
    id: id ?? this.id,
    title: title ?? this.title,
    genre: genre ?? this.genre,
    platform: platform ?? this.platform,
    releaseYear: releaseYear ?? this.releaseYear,
    developerId: developerId ?? this.developerId,
    price: price ?? this.price,
    rating: rating ?? this.rating,
    sku: sku ?? this.sku,
    description: description ?? this.description,
    ageRating: ageRating ?? this.ageRating,
    publisherId: publisherId ?? this.publisherId,
    developerIds: developerIds ?? this.developerIds,
    genreIds: genreIds ?? this.genreIds,
    imageUrl: imageUrl ?? this.imageUrl,
    copiesTotal: copiesTotal ?? this.copiesTotal,
    copiesAvailable: copiesAvailable ?? this.copiesAvailable,
    deletedAt: clearDeletedAt ? null : deletedAt ?? this.deletedAt,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'genre': genre,
    'platform': platform,
    'releaseYear': releaseYear,
    'developerId': developerId,
    'price': price,
    'rating': rating,
    'sku': sku,
    'description': description,
    'ageRating': ageRating,
    'publisherId': publisherId,
    'developerIds': developerIds,
    'genreIds': genreIds,
    'imageUrl': imageUrl,
    'copiesTotal': copiesTotal,
    'copiesAvailable': copiesAvailable,
    'deletedAt': deletedAt?.toIso8601String(),
  };

  factory Game.fromJson(Map<String, dynamic> json) {
    final developers = jsonIds(json['developerIds']);
    final legacyDeveloper = jsonInt(json['developerId']);
    return Game(
      id: jsonInt(json['id']),
      title: jsonString(json['title']),
      genre: jsonString(json['genre']),
      platform: jsonString(json['platform']),
      releaseYear: jsonInt(json['releaseYear']),
      developerId: legacyDeveloper > 0
          ? legacyDeveloper
          : (developers.isEmpty ? 0 : developers.first),
      price: jsonDouble(json['price']),
      rating: jsonDouble(json['rating']),
      sku: jsonString(json['sku']),
      description: jsonString(json['description']),
      ageRating: jsonInt(json['ageRating']),
      publisherId: jsonInt(json['publisherId']),
      developerIds: developers.isNotEmpty
          ? developers
          : (legacyDeveloper > 0 ? [legacyDeveloper] : []),
      genreIds: jsonIds(json['genreIds']),
      imageUrl: jsonString(json['imageUrl']),
      copiesTotal: jsonInt(json['copiesTotal'], 1),
      copiesAvailable: jsonInt(json['copiesAvailable'], 1),
      deletedAt: jsonDate(json['deletedAt']),
    );
  }
}
