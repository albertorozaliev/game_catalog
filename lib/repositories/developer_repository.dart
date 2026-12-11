import '../models/developer.dart';

class DeveloperRepository {
  final List<Developer> _developers = [
    Developer(
      id: '1',
      name: 'CD Projekt Red',
      country: 'Poland',
      foundedYear: 1994,
      website: 'https://www.cdprojekt.com',
    ),
    Developer(
      id: '2',
      name: 'Mojang Studios',
      country: 'Sweden',
      foundedYear: 2009,
      website: 'https://www.minecraft.net',
    ),
    Developer(
      id: '3',
      name: 'Rockstar Games',
      country: 'USA',
      foundedYear: 1998,
      website: 'https://www.rockstargames.com',
    ),
    Developer(
      id: '4',
      name: 'Naughty Dog',
      country: 'USA',
      foundedYear: 1984,
      website: 'https://www.naughtydog.com',
    ),
    Developer(
      id: '5',
      name: 'Santa Monica Studio',
      country: 'USA',
      foundedYear: 1999,
      website: 'https://sms.playstation.com',
    ),
    Developer(
      id: '6',
      name: 'Guerrilla Games',
      country: 'Netherlands',
      foundedYear: 2000,
      website: 'https://www.guerrilla-games.com',
    ),
    Developer(
      id: '7',
      name: 'Kojima Productions',
      country: 'Japan',
      foundedYear: 2015,
      website: 'https://www.kojimaproductions.jp',
    ),
    Developer(
      id: '8',
      name: 'Capcom',
      country: 'Japan',
      foundedYear: 1979,
      website: 'https://www.capcom.com',
    ),
  ];

  List<Developer> getAll() => List.unmodifiable(_developers);

  Developer? getById(String id) {
    try {
      return _developers.firstWhere((developer) => developer.id == id);
    } catch (_) {
      return null;
    }
  }

  void add(Developer developer) {
    _developers.add(developer);
  }

  void update(Developer updatedDeveloper) {
    final index = _developers.indexWhere(
      (developer) => developer.id == updatedDeveloper.id,
    );

    if (index != -1) {
      _developers[index] = updatedDeveloper;
    }
  }

  void delete(String id) {
    final index = _developers.indexWhere((developer) => developer.id == id);

    if (index != -1) {
      _developers[index] = _developers[index].copyWith(
        deletedAt: DateTime.now(),
      );
    }
  }

  void deleteMany(List<String> ids) {
    for (final id in ids) {
      delete(id);
    }
  }

  void restore(String id) {
    final index = _developers.indexWhere((developer) => developer.id == id);

    if (index != -1) {
      _developers[index] = _developers[index].copyWith(clearDeletedAt: true);
    }
  }

  void permanentlyDelete(String id) {
    _developers.removeWhere((developer) => developer.id == id);
  }
}
