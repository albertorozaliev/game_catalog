import '../models/page.dart';
import '../models/json_helpers.dart';
import '../network/api_client.dart';
import '../network/request_handle.dart';
import 'catalog_repository.dart';

class ApiCatalogRepository {
  final ApiClient client;
  final CatalogKind kind;
  ApiCatalogRepository(this.client, this.kind);
  String get path => '/api/${kind.path}';

  Future<AppPage<Object>> list(
    Map<String, dynamic> query, {
    RequestHandle? handle,
  }) async {
    final response = await client.request(
      'GET',
      path,
      query: query,
      handle: handle,
    );
    final data = jsonObject(response.data);
    final items = data['items'] is List
        ? (data['items'] as List)
              .whereType<Map>()
              .map((item) => decodeRecord(kind, jsonObject(item)))
              .toList()
        : <Object>[];
    return AppPage<Object>(
      content: items,
      currentPage: jsonInt(data['page']),
      pageSize: jsonInt(data['pageSize'], 10),
      totalElements: jsonInt(data['totalItems']),
    );
  }

  Future<Object> get(int id, {RequestHandle? handle}) async {
    final response = await client.request('GET', '$path/$id', handle: handle);
    return decodeRecord(kind, jsonObject(response.data));
  }

  Future<Object> put(Object record, {bool create = false}) async {
    final response = await client.request(
      create ? 'POST' : 'PATCH',
      create ? path : '$path/${recordId(record)}',
      data: recordJson(record),
    );
    return decodeRecord(kind, jsonObject(response.data));
  }

  Future<void> delete(int id, {bool permanent = false}) async {
    await client.request(
      'DELETE',
      permanent ? '$path/$id/permanent' : '$path/$id',
    );
  }

  Future<Object> restore(int id) async {
    final response = await client.request('POST', '$path/$id/restore');
    return decodeRecord(kind, jsonObject(response.data));
  }

  Future<void> bulkDelete(List<int> ids, {bool permanent = false}) async {
    await client.request(
      'POST',
      '$path/bulk-delete',
      data: {'ids': ids, 'permanent': permanent},
    );
  }

  Future<Object> claim(int id) async {
    final response = await client.request('POST', '/api/games/$id/claim');
    return decodeRecord(CatalogKind.games, jsonObject(response.data));
  }
}
