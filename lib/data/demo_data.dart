import '../models/developer.dart';
import '../models/game.dart';
import '../models/genre.dart';
import '../models/player.dart';
import '../models/publisher.dart';
import '../repositories/developer_repository.dart';
import '../repositories/game_repository.dart';

class DemoData {
  static List<Developer> developers() => [
    ...DeveloperRepository().getAll(),
    Developer(
      id: '9',
      name: 'CD Projekt',
      country: 'Poland',
      foundedYear: 1994,
      website: 'https://www.cdprojekt.com',
      description: 'Издательская и игровая студия',
    ),
    Developer(
      id: '10',
      name: 'FromSoftware',
      country: 'Japan',
      foundedYear: 1986,
      website: 'https://www.fromsoftware.jp',
      description: 'Разработчик ролевых игр',
    ),
  ];

  static List<Genre> genres() => [
    Genre(id: '1', name: 'RPG', description: 'Ролевые игры'),
    Genre(id: '2', name: 'Action', description: 'Экшен'),
    Genre(id: '3', name: 'Adventure', description: 'Приключения'),
    Genre(id: '4', name: 'Horror', description: 'Ужасы'),
    Genre(id: '5', name: 'Sandbox', description: 'Песочницы'),
    Genre(id: '6', name: 'Strategy', description: 'Стратегии'),
    Genre(id: '7', name: 'Simulation', description: 'Симуляторы'),
    Genre(id: '8', name: 'Indie', description: 'Независимые игры'),
  ];

  static List<Publisher> publishers() => [
    Publisher(
      id: '1',
      name: 'CD Projekt',
      country: 'Poland',
      foundedYear: 1994,
      email: 'contact@cdprojekt.com',
      website: 'https://www.cdprojekt.com',
      developerIds: ['1', '9'],
    ),
    Publisher(
      id: '2',
      name: 'Xbox Game Studios',
      country: 'USA',
      foundedYear: 2000,
      email: 'contact@xbox.com',
      website: 'https://www.xbox.com',
      developerIds: ['2'],
    ),
    Publisher(
      id: '3',
      name: 'Rockstar Games',
      country: 'USA',
      foundedYear: 1998,
      email: 'contact@rockstargames.com',
      website: 'https://www.rockstargames.com',
      developerIds: ['3'],
    ),
    Publisher(
      id: '4',
      name: 'Sony Interactive Entertainment',
      country: 'Japan',
      foundedYear: 1993,
      email: 'contact@playstation.com',
      website: 'https://www.playstation.com',
      developerIds: ['4', '5'],
    ),
    Publisher(
      id: '5',
      name: 'PlayStation Studios',
      country: 'USA',
      foundedYear: 2005,
      email: 'studios@playstation.com',
      website: 'https://www.playstation.com',
      developerIds: ['5', '6'],
    ),
    Publisher(
      id: '6',
      name: 'Capcom',
      country: 'Japan',
      foundedYear: 1979,
      email: 'contact@capcom.com',
      website: 'https://www.capcom.com',
      developerIds: ['7', '8', '10'],
    ),
  ];

  static String publisherForDeveloper(String id) => switch (id) {
    '1' => '1',
    '2' => '2',
    '3' => '3',
    '4' => '4',
    '5' || '6' => '5',
    _ => '6',
  };
  static String genreForName(String name) => switch (name) {
    'RPG' => '1',
    'Action' => '2',
    'Adventure' => '3',
    'Horror' => '4',
    'Sandbox' => '5',
    _ => '8',
  };

  static List<Game> games() {
    final existing = GameRepository().getAll().map((game) {
      final extraDeveloper = game.developerId == '1' && game.id == '1'
          ? '9'
          : null;
      final developers = [
        game.developerId,
        if (extraDeveloper != null) extraDeveloper,
      ];
      final genre = genreForName(game.genre);
      return game.copyWith(
        sku: 'GC-${game.id.toString().padLeft(4, '0')}',
        description: '${game.title} — игра жанра ${game.genre}.',
        ageRating: game.genre == 'Horror' ? 18 : 12,
        publisherId: publisherForDeveloper(game.developerId),
        developerIds: developers,
        genreIds: [genre, if (game.id == '1' || game.id == '3') '3'],
        copiesTotal: 100 + int.parse(game.id) * 5,
        copiesAvailable: 70 + int.parse(game.id) * 3,
      );
    }).toList();
    return [
      ...existing,
      Game(
        id: '21',
        title: 'Elden Ring',
        genre: 'RPG',
        platform: 'PC',
        releaseYear: 2022,
        developerId: '10',
        price: 59.99,
        rating: 9.7,
        sku: 'GC-0021',
        description: 'Ролевая игра в открытом мире',
        ageRating: 16,
        publisherId: '6',
        developerIds: ['10', '8'],
        genreIds: ['1', '2'],
        copiesTotal: 300,
        copiesAvailable: 142,
      ),
      Game(
        id: '22',
        title: 'Sekiro',
        genre: 'Action',
        platform: 'PC',
        releaseYear: 2019,
        developerId: '10',
        price: 49.99,
        rating: 9.3,
        sku: 'GC-0022',
        description: 'Приключенческий экшен',
        ageRating: 18,
        publisherId: '6',
        developerIds: ['10'],
        genreIds: ['2', '3'],
        copiesTotal: 220,
        copiesAvailable: 84,
      ),
      Game(
        id: '23',
        title: 'Minecraft Legends',
        genre: 'Strategy',
        platform: 'PC',
        releaseYear: 2023,
        developerId: '2',
        price: 39.99,
        rating: 7.1,
        sku: 'GC-0023',
        description: 'Стратегия во вселенной Minecraft',
        ageRating: 7,
        publisherId: '2',
        developerIds: ['2'],
        genreIds: ['5', '6'],
        copiesTotal: 180,
        copiesAvailable: 90,
      ),
      Game(
        id: '24',
        title: 'Gran Turismo 7',
        genre: 'Simulation',
        platform: 'PS5',
        releaseYear: 2022,
        developerId: '5',
        price: 59.99,
        rating: 8.5,
        sku: 'GC-0024',
        description: 'Симулятор автогонок',
        ageRating: 3,
        publisherId: '5',
        developerIds: ['5'],
        genreIds: ['7'],
        copiesTotal: 150,
        copiesAvailable: 68,
      ),
      Game(
        id: '25',
        title: 'The Last of Us Part II',
        genre: 'Adventure',
        platform: 'PS5',
        releaseYear: 2020,
        developerId: '4',
        price: 49.99,
        rating: 9.4,
        sku: 'GC-0025',
        description: 'Приключенческая игра',
        ageRating: 18,
        publisherId: '4',
        developerIds: ['4'],
        genreIds: ['3', '2'],
        copiesTotal: 240,
        copiesAvailable: 115,
      ),
    ];
  }

  static List<Player> players() => List.generate(10, (index) {
    final id = (index + 1).toString();
    return Player(
      id: id,
      fullName: 'Игрок $id',
      username: 'player$id',
      email: 'player$id@example.com',
      profile: PlayerProfile(
        id: id,
        playerId: id,
        country: ['Россия', 'Польша', 'Япония', 'США'][index % 4],
        favoritePlatform: index.isEven ? 'PC' : 'PS5',
        registrationDate: DateTime(2020 + index % 5, 1 + index % 12, 10),
        bio: 'Любит компьютерные игры и жанр ${genres()[index % 8].name}.',
      ),
    );
  });
}
