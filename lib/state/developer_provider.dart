
import 'package:flutter/foundation.dart';

import '../models/developer.dart';
import '../models/page.dart';
import '../repositories/developer_repository.dart';

class DeveloperProvider extends ChangeNotifier {
  final DeveloperRepository _repository = DeveloperRepository();


  
  String searchQuery = '';

  String sortField = 'name';
  bool ascending = true;

  int currentPage = 0;
  int pageSize = 10;

  bool showDeleted = false;

  List<Developer> get allDevelopers => _repository.getAll();

  List<Developer> get developers => filteredDevelopers;

  List<Developer> get filteredDevelopers {
    var result = _repository.getAll().where((developer) {
      final matchesDeleted = showDeleted
          ? developer.deletedAt != null
          : developer.deletedAt == null;

      final query = searchQuery.toLowerCase();

      final matchesSearch =
          developer.name.toLowerCase().contains(query) ||
          developer.country.toLowerCase().contains(query);

      return matchesDeleted && matchesSearch;
    }).toList();

    result.sort((a, b) {
      int comparison;

      switch (sortField) {
        case 'country':
          comparison = a.country.compareTo(b.country);
          break;
        case 'year':
          comparison = a.foundedYear.compareTo(b.foundedYear);
          break;
        default:
          comparison = a.name.compareTo(b.name);
      }

      return ascending ? comparison : -comparison;
    });

    return result;
  }

  AppPage<Developer> get currentPageData {
    final data = filteredDevelopers;

    final start = currentPage * pageSize;
    final end = (start + pageSize).clamp(0, data.length);

    final content = start >= data.length
        ? <Developer>[]
        : data.sublist(start, end);

    return AppPage<Developer>(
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
    currentPage = page.clamp(
      0,
      currentPageData.totalPages - 1,
    );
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

  Developer? getById(int id) {
  return _repository.getById(id);
}

  void addDeveloper(Developer developer) {
    _repository.add(developer);
    notifyListeners();
  }

  void updateDeveloper(Developer developer) {
    _repository.update(developer);
    notifyListeners();
  }

  void deleteDeveloper(int id) {
    _repository.delete(id);
    notifyListeners();
  }

  void deleteSelectedDevelopers(List<int> ids) {
    _repository.deleteMany(ids);
    notifyListeners();
  }

  void restoreDeveloper(int id) {
    _repository.restore(id);
    notifyListeners();
  }

  void permanentlyDeleteDeveloper(int id) {
    _repository.permanentlyDelete(id);
    notifyListeners();
  }
}
