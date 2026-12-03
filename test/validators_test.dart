import 'package:flutter_test/flutter_test.dart';
import 'package:game_catalog/utils/validators.dart';

void main() {
  test('обязательность и длина текста', () {
    final validate = Validators.text('название', min: 2, max: 5);
    expect(validate(''), isNotNull);
    expect(validate('а'), isNotNull);
    expect(validate('слишком длинно'), isNotNull);
    expect(validate('Игра'), isNull);
  });
  test('диапазоны чисел и бесплатные игры', () {
    expect(Validators.integer('год', min: 1970, max: 2030)('1960'), isNotNull);
    expect(Validators.integer('год', min: 1970, max: 2030)('2020'), isNull);
    expect(Validators.decimal('цена')('-1'), isNotNull);
    expect(Validators.decimal('цена')('0'), isNull);
    expect(Validators.decimal('цена')('12,5'), isNull);
  });
  test('почта, URL и дата', () {
    expect(Validators.email('bad@'), isNotNull);
    expect(Validators.email('User@example.com'), isNull);
    expect(Validators.url()('ftp://example.com'), isNotNull);
    expect(Validators.url()('https://example.com'), isNull);
    expect(Validators.date('2024-02-30'), isNotNull);
    expect(Validators.date('2024-02-29'), isNull);
  });
}
