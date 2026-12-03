int jsonInt(Object? value, [int fallback = 0]) => value is num
    ? value.toInt()
    : int.tryParse(value?.toString() ?? '') ?? fallback;

double jsonDouble(Object? value, [double fallback = 0]) => value is num
    ? value.toDouble()
    : double.tryParse(value?.toString() ?? '') ?? fallback;

String jsonString(Object? value, [String fallback = '']) =>
    value is String ? value : fallback;

List<int> jsonIds(Object? value) => value is List
    ? value.map((item) => jsonInt(item)).where((id) => id > 0).toSet().toList()
    : <int>[];

DateTime? jsonDate(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;

Map<String, dynamic> jsonObject(Object? value) => value is Map
    ? value.map((key, item) => MapEntry(key.toString(), item))
    : <String, dynamic>{};
