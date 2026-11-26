
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../state/game_provider.dart';

class GameUrlSync extends StatefulWidget {
  final Widget child;

  const GameUrlSync({
    super.key,
    required this.child,
  });

  @override
  State<GameUrlSync> createState() => _GameUrlSyncState();
}

class _GameUrlSyncState extends State<GameUrlSync> {
  late final GameProvider _provider;

  GoRouter? _router;
  bool _applyingUrl = false;
  String? _lastUrl;

  @override
  void initState() {
    super.initState();

    _provider = context.read<GameProvider>();
    _provider.addListener(_onProviderChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    final router = GoRouter.of(context);

    if (_router != router) {
      _router?.routeInformationProvider.removeListener(
        _onRouteChanged,
      );

      _router = router;
      _router!.routeInformationProvider.addListener(
        _onRouteChanged,
      );

      _applyUrl(_router!.routeInformationProvider.value.uri);
    }
  }

  void _onRouteChanged() {
    final uri = _router?.routeInformationProvider.value.uri;

    if (uri != null) {
      _applyUrl(uri);
    }
  }

  void _applyUrl(Uri uri) {
    if (uri.path != '/games') return;

    final url = uri.toString();
    if (_lastUrl == url) return;

    _lastUrl = url;
    _applyingUrl = true;

    final query = uri.queryParameters;

    _provider.searchQuery = query['search'] ?? '';
    _provider.selectedGenre = query['genre'];
    _provider.selectedPlatform = query['platform'];

    _provider.minYear = int.tryParse(query['minYear'] ?? '');
    _provider.maxYear = int.tryParse(query['maxYear'] ?? '');

    final sort = query['sort'] ?? 'title';
    const allowedSorts = ['title', 'year', 'price', 'rating'];

    _provider.sortField = allowedSorts.contains(sort)
        ? sort
        : 'title';

    _provider.ascending = query['order'] != 'desc';

    final size = int.tryParse(query['size'] ?? '') ?? 10;
    _provider.pageSize = [10, 25, 50].contains(size) ? size : 10;

    _provider.showDeleted = query['deleted'] == 'true';

    final requestedPage =
        int.tryParse(query['page'] ?? '') ?? 0;

    _provider.currentPage = requestedPage < 0 ? 0 : requestedPage;

    final totalPages = _provider.currentPageData.totalPages;

    if (_provider.currentPage >= totalPages) {
      _provider.currentPage = totalPages - 1;
    }

    _provider.notifyFromUrl();
    _applyingUrl = false;
  }

  void _onProviderChanged() {
    if (_applyingUrl || _router == null) return;

    final query = <String, String>{};

    if (_provider.searchQuery.isNotEmpty) {
      query['search'] = _provider.searchQuery;
    }

    if (_provider.selectedGenre != null) {
      query['genre'] = _provider.selectedGenre!;
    }

    if (_provider.selectedPlatform != null) {
      query['platform'] = _provider.selectedPlatform!;
    }

    if (_provider.minYear != null) {
      query['minYear'] = _provider.minYear.toString();
    }

    if (_provider.maxYear != null) {
      query['maxYear'] = _provider.maxYear.toString();
    }

    query['sort'] = _provider.sortField;
    query['order'] = _provider.ascending ? 'asc' : 'desc';
    query['page'] = _provider.currentPage.toString();
    query['size'] = _provider.pageSize.toString();

    if (_provider.showDeleted) {
      query['deleted'] = 'true';
    }

    final uri = Uri(
      path: '/games',
      queryParameters: query,
    );

    final newUrl = uri.toString();

    if (_lastUrl == newUrl) return;

    _lastUrl = newUrl;
    _router!.go(newUrl);
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);

    _router?.routeInformationProvider.removeListener(
      _onRouteChanged,
    );

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
