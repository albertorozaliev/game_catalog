typedef FieldValidator = String? Function(String? value);

class Validators {
  static FieldValidator text(
    String label, {
    int min = 2,
    int max = 160,
    bool optional = false,
  }) => (value) {
    final input = (value ?? '').trim();
    if (input.isEmpty) return optional ? null : 'Введите $label';
    if (input.length < min) {
      return 'Поле «$label» должно содержать не менее $min символов';
    }
    if (input.length > max) {
      return 'Поле «$label» должно содержать не более $max символов';
    }
    return null;
  };

  static FieldValidator integer(
    String label, {
    required int min,
    required int max,
  }) => (value) {
    final input = (value ?? '').trim();
    final parsed = int.tryParse(input);
    if (parsed == null) return 'Укажите корректное число: $label';
    if (parsed < min || parsed > max) {
      return 'Поле «$label»: допустимо от $min до $max';
    }
    return null;
  };

  static FieldValidator decimal(
    String label, {
    double min = 0,
    double max = 1000000,
  }) => (value) {
    final parsed = double.tryParse((value ?? '').trim().replaceAll(',', '.'));
    if (parsed == null || !parsed.isFinite) {
      return 'Укажите корректное число: $label';
    }
    if (parsed < min || parsed > max) {
      return 'Поле «$label»: допустимо от $min до $max';
    }
    return null;
  };

  static String? email(String? value) {
    final input = (value ?? '').trim();
    if (input.isEmpty ||
        input.length > 254 ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(input)) {
      return 'Введите корректный адрес электронной почты';
    }
    return null;
  }

  static FieldValidator url({bool optional = false}) => (value) {
    final input = (value ?? '').trim();
    if (input.isEmpty) return optional ? null : 'Введите адрес сайта';
    final uri = Uri.tryParse(input);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        uri.host.isEmpty) {
      return 'Введите корректный URL (http:// или https://)';
    }
    return null;
  };

  static String? date(String? value) {
    final input = (value ?? '').trim();
    if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(input)) {
      return 'Введите дату в формате ГГГГ-ММ-ДД';
    }
    final parsed = DateTime.tryParse(input);
    if (parsed == null ||
        parsed.toIso8601String().substring(0, 10) != input ||
        parsed.isAfter(DateTime.now())) {
      return 'Укажите корректную дату не позднее сегодняшней';
    }
    return null;
  }
}
