import '../models/game.dart';

class GameRepository {
  final List<Game> _games = [
    Game(
      id: '1',
      title: 'The Witcher 3',
      genre: 'RPG',
      platform: 'PC',
      releaseYear: 2015,
      developerId: '1',
      price: 29.99,
      rating: 9.8,
    ),
    Game(
      id: '2',
      title: 'Cyberpunk 2077',
      genre: 'RPG',
      platform: 'PC',
      releaseYear: 2020,
      developerId: '1',
      price: 39.99,
      rating: 8.5,
    ),
    Game(
      id: '3',
      title: 'Minecraft',
      genre: 'Sandbox',
      platform: 'PC',
      releaseYear: 2011,
      developerId: '2',
      price: 26.95,
      rating: 9.5,
    ),
    Game(
      id: '4',
      title: 'Grand Theft Auto V',
      genre: 'Action',
      platform: 'PC',
      releaseYear: 2013,
      developerId: '3',
      price: 29.99,
      rating: 9.2,
    ),
    Game(
      id: '5',
      title: 'Red Dead Redemption 2',
      genre: 'Action',
      platform: 'PC',
      releaseYear: 2018,
      developerId: '3',
      price: 39.99,
      rating: 9.7,
    ),
    Game(
      id: '6',
      title: 'The Last of Us',
      genre: 'Adventure',
      platform: 'PS5',
      releaseYear: 2022,
      developerId: '4',
      price: 49.99,
      rating: 9.1,
    ),
    Game(
      id: '7',
      title: 'God of War',
      genre: 'Action',
      platform: 'PC',
      releaseYear: 2018,
      developerId: '5',
      price: 39.99,
      rating: 9.6,
    ),
    Game(
      id: '8',
      title: 'Horizon Zero Dawn',
      genre: 'Adventure',
      platform: 'PC',
      releaseYear: 2017,
      developerId: '6',
      price: 29.99,
      rating: 8.9,
    ),
    Game(
      id: '9',
      title: 'Death Stranding',
      genre: 'Adventure',
      platform: 'PC',
      releaseYear: 2019,
      developerId: '7',
      price: 39.99,
      rating: 8.4,
    ),
    Game(
      id: '10',
      title: 'Resident Evil 4',
      genre: 'Horror',
      platform: 'PS5',
      releaseYear: 2023,
      developerId: '8',
      price: 49.99,
      rating: 9.3,
    ),
    Game(
      id: '11',
      title: 'The Witcher 2',
      genre: 'RPG',
      platform: 'PC',
      releaseYear: 2011,
      developerId: '1',
      price: 19.99,
      rating: 8.7,
    ),
    Game(
      id: '12',
      title: 'Minecraft Dungeons',
      genre: 'Adventure',
      platform: 'PC',
      releaseYear: 2020,
      developerId: '2',
      price: 19.99,
      rating: 7.8,
    ),
    Game(
      id: '13',
      title: 'Bully',
      genre: 'Action',
      platform: 'PC',
      releaseYear: 2006,
      developerId: '3',
      price: 14.99,
      rating: 8.2,
    ),
    Game(
      id: '14',
      title: 'Uncharted 4',
      genre: 'Adventure',
      platform: 'PS5',
      releaseYear: 2016,
      developerId: '4',
      price: 29.99,
      rating: 9.4,
    ),
    Game(
      id: '15',
      title: 'Ghost of Sparta',
      genre: 'Action',
      platform: 'PS5',
      releaseYear: 2010,
      developerId: '5',
      price: 19.99,
      rating: 8.6,
    ),
    Game(
      id: '16',
      title: 'Horizon Forbidden West',
      genre: 'Adventure',
      platform: 'PS5',
      releaseYear: 2022,
      developerId: '6',
      price: 49.99,
      rating: 9.0,
    ),
    Game(
      id: '17',
      title: 'Death Stranding 2',
      genre: 'Adventure',
      platform: 'PS5',
      releaseYear: 2025,
      developerId: '7',
      price: 59.99,
      rating: 8.8,
    ),
    Game(
      id: '18',
      title: 'Resident Evil Village',
      genre: 'Horror',
      platform: 'PC',
      releaseYear: 2021,
      developerId: '8',
      price: 39.99,
      rating: 8.9,
    ),
    Game(
      id: '19',
      title: 'Resident Evil 7',
      genre: 'Horror',
      platform: 'PC',
      releaseYear: 2017,
      developerId: '8',
      price: 19.99,
      rating: 8.5,
    ),
    Game(
      id: '20',
      title: 'Grand Theft Auto IV',
      genre: 'Action',
      platform: 'PC',
      releaseYear: 2008,
      developerId: '3',
      price: 19.99,
      rating: 8.8,
    ),
  ];

  List<Game> getAll() => List.unmodifiable(_games);

  Game? getById(String id) {
    try {
      return _games.firstWhere((game) => game.id == id);
    } catch (_) {
      return null;
    }
  }

  void add(Game game) {
    _games.add(game);
  }

  void update(Game updatedGame) {
    final index = _games.indexWhere((game) => game.id == updatedGame.id);

    if (index != -1) {
      _games[index] = updatedGame;
    }
  }

  void delete(String id) {
    final index = _games.indexWhere((game) => game.id == id);

    if (index != -1) {
      _games[index] = _games[index].copyWith(deletedAt: DateTime.now());
    }
  }

  void deleteMany(List<String> ids) {
    for (final id in ids) {
      delete(id);
    }
  }

  void restore(String id) {
    final index = _games.indexWhere((game) => game.id == id);

    if (index != -1) {
      _games[index] = _games[index].copyWith(clearDeletedAt: true);
    }
  }

  void permanentlyDelete(String id) {
    _games.removeWhere((game) => game.id == id);
  }
}
