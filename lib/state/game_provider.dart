
import 'package:flutter/foundation.dart';

import '../models/game.dart';
import '../models/page.dart';
import '../repositories/game_repository.dart';

class GameProvider extends ChangeNotifier {
  final GameRepository _repository = GameRepository();

  String searchQuery = '';
  String? selectedGenre;
  String? selectedPlatform;
  int? minYear;
  int? maxYear;

  String sortField = 'title';
  bool ascending = true;

  int currentPage = 0;
  int pageSize = 10;
   
  void notifyFromUrl() {
  notifyListeners();
}
   
  bool showDeleted = false;

  List<Game> get allGames => _repository.getAll();

  List<Game> get games => filteredGames;

  List<Game> get filteredGames {
    var result = _repository.getAll().where((game) {
      final matchesDeleted = showDeleted
          ? game.deletedAt != null
          : game.deletedAt == null;

      final query = searchQuery.toLowerCase();

      final matchesSearch = game.title.toLowerCase().contains(query) ||
          game.genre.toLowerCase().contains(query);

      final matchesGenre =
          selectedGenre == null || game.genre == selectedGenre;

      final matchesPlatform =
          selectedPlatform == null || game.platform == selectedPlatform;

      final matchesMinYear =
          minYear == null || game.releaseYear >= minYear!;

      final matchesMaxYear =
          maxYear == null || game.releaseYear <= maxYear!;

      return matchesDeleted &&
          matchesSearch &&
          matchesGenre &&
          matchesPlatform &&
          matchesMinYear &&
          matchesMaxYear;
    }).toList();

    result.sort((a, b) {
      int comparison;

      switch (sortField) {
        case 'year':
          comparison = a.releaseYear.compareTo(b.releaseYear);
          break;
        case 'price':
          comparison = a.price.compareTo(b.price);
          break;
        case 'rating':
          comparison = a.rating.compareTo(b.rating);
          break;
        default:
          comparison = a.title.compareTo(b.title);
      }

      return ascending ? comparison : -comparison;
    });

    return result;
  }

  AppPage<Game> get currentPageData {
    final data = filteredGames;

    final start = currentPage * pageSize;
    final end = (start + pageSize).clamp(0, data.length);

    final content = start >= data.length
        ? <Game>[]
        : data.sublist(start, end);

    return AppPage<Game>(
      content: content,
      currentPage: currentPage,
      pageSize: pageSize,
      totalElements: data.length,
    );
  }

  void setSearch(String value) {
    searchQuery = value;
    currentPage = 0;
    notifyListeners();
  }

  void setGenre(String? value) {
    selectedGenre = value;
    currentPage = 0;
    notifyListeners();
  }

  void setPlatform(String? value) {
    selectedPlatform = value;
    currentPage = 0;
    notifyListeners();
  }

  void setYearRange(int? min, int? max) {
    minYear = min;
    maxYear = max;
    currentPage = 0;
    notifyListeners();
  }

  void setSort(String field) {
    if (sortField == field) {
      ascending = !ascending;
    } else {
      sortField = field;
      ascending = true;
    }

    notifyListeners();
  }

  void setPage(int page) {
    final totalPages = currentPageData.totalPages;
    currentPage = page.clamp(0, totalPages - 1);
    notifyListeners();
  }

  void setPageSize(int size) {
    pageSize = size;
    currentPage = 0;
    notifyListeners();
  }

  void setShowDeleted(bool value) {
    showDeleted = value;
    currentPage = 0;
    notifyListeners();
  }

  void clearFilters() {
    searchQuery = '';
    selectedGenre = null;
    selectedPlatform = null;
    minYear = null;
    maxYear = null;
    currentPage = 0;
    notifyListeners();
  }

  Game? getById(int id) => _repository.getById(id);
   
   
  void addGame(Game game) {
    _repository.add(game);
    notifyListeners();
  }

  void updateGame(Game game) {
    _repository.update(game);
    notifyListeners();
  }

  void deleteGame(int id) {
    _repository.delete(id);
    notifyListeners();
  }

  void deleteSelectedGames(List<int> ids) {
    _repository.deleteMany(ids);
    notifyListeners();
  }

  void restoreGame(int id) {
    _repository.restore(id);
    notifyListeners();
  }

  void permanentlyDeleteGame(int id) {
    _repository.permanentlyDelete(id);
    notifyListeners();
  }
}
