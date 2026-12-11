import 'json_helpers.dart';

class PlayerProfile {
  final String id;
  final String playerId;
  final String country;
  final String favoritePlatform;
  final DateTime registrationDate;
  final String bio;
  PlayerProfile({
    required this.id,
    required this.playerId,
    required this.country,
    required this.favoritePlatform,
    required this.registrationDate,
    required this.bio,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'playerId': playerId,
    'country': country,
    'favoritePlatform': favoritePlatform,
    'registrationDate': registrationDate.toIso8601String(),
    'bio': bio,
  };
  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    id: jsonId(json['id']),
    playerId: jsonId(json['playerId']),
    country: jsonString(json['country']),
    favoritePlatform: jsonString(json['favoritePlatform']),
    registrationDate: jsonDate(json['registrationDate']) ?? DateTime(2000),
    bio: jsonString(json['bio']),
  );
}

class Player {
  final String id;
  final String fullName;
  final String username;
  final String email;
  final PlayerProfile profile;
  final DateTime? deletedAt;
  Player({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    required this.profile,
    this.deletedAt,
  });
  Map<String, dynamic> toJson() => {
    'id': id,
    'fullName': fullName,
    'username': username,
    'email': email,
    'profile': profile.toJson(),
    'deletedAt': deletedAt?.toIso8601String(),
  };
  factory Player.fromJson(Map<String, dynamic> json) => Player(
    id: jsonId(json['id']),
    fullName: jsonString(json['fullName']),
    username: jsonString(json['username']),
    email: jsonString(json['email']),
    profile: PlayerProfile.fromJson(jsonObject(json['profile'])),
    deletedAt: jsonDate(json['deletedAt']),
  );
}
