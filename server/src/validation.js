class HttpError extends Error {
  constructor(status, message, errors = undefined, extra = undefined) {
    super(message);
    this.status = status;
    this.errors = errors;
    this.extra = extra;
  }
}

function validate(kind, input, database, id = 0) {
  const errors = {};
  const add = (field, message) => (errors[field] ??= []).push(message);
  const text = (field, label, min = 2, max = 160, optional = false) => {
    const value = input[field];
    if (typeof value !== 'string' || !value.trim()) {
      if (!optional) add(field, `Введите ${label}`);
      return;
    }
    if (value.trim().length < min || value.trim().length > max) {
      add(field, `Поле «${label}»: допустимо от ${min} до ${max} символов`);
    }
  };
  const number = (field, label, min, max, integer = true) => {
    const value = input[field];
    const parsed = typeof value === 'number' ? value :
      typeof value === 'string' && value.trim() ? Number(value.replace(',', '.')) : NaN;
    if (!Number.isFinite(parsed) || (integer && !Number.isInteger(parsed)) ||
        parsed < min || parsed > max) {
      add(field, `Поле «${label}»: допустимо от ${min} до ${max}`);
    }
  };
  const email = (field) => {
    const value = input[field];
    if (typeof value !== 'string' || value.length > 254 ||
        !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value.trim())) {
      add(field, 'Введите корректный адрес электронной почты');
    }
  };
  const url = (field, optional = false) => {
    const value = input[field];
    if (optional && (value == null || value === '')) return;
    try {
      const parsed = new URL(value);
      if (!['http:', 'https:'].includes(parsed.protocol)) throw Error();
    } catch (_) { add(field, 'Введите корректный URL'); }
  };
  const ids = (field, label, relation, required = true) => {
    const value = input[field];
    if (!Array.isArray(value) || (required && value.length === 0)) {
      add(field, `Выберите ${label}`);
      return [];
    }
    const unique = new Set();
    for (const item of value) {
      if (!Number.isInteger(item) || item < 1 || unique.has(item) ||
          !database.get(relation, item) || database.get(relation, item).deletedAt) {
        add(field, `Указаны некорректные связанные записи: ${label}`);
        return [];
      }
      unique.add(item);
    }
    return value;
  };
  const currentYear = new Date().getFullYear();
  if (kind === 'games') {
    text('title', 'название игры');
    text('sku', 'артикул SKU', 2, 40);
    text('description', 'описание', 5, 1000);
    text('platform', 'платформу', 2, 40);
    number('releaseYear', 'год выпуска', 1970, currentYear + 2);
    number('price', 'цена', 0, 1000000, false);
    number('rating', 'рейтинг', 0, 10, false);
    number('ageRating', 'возрастное ограничение', 0, 18);
    number('copiesTotal', 'всего копий', 1, 1000000);
    number('copiesAvailable', 'доступно копий', 0, 1000000);
    if (Number.isFinite(Number(input.copiesAvailable)) &&
        Number(input.copiesAvailable) > Number(input.copiesTotal)) {
      add('copiesAvailable', 'Количество доступных копий превышает общее количество');
    }
    url('imageUrl', true);
    const publisher = database.get('publishers', input.publisherId);
    if (!Number.isInteger(input.publisherId) || !publisher || publisher.deletedAt) {
      add('publisherId', 'Выберите издателя');
    }
    const developers = ids('developerIds', 'хотя бы одного разработчика', 'developers');
    ids('genreIds', 'хотя бы один жанр', 'genres');
    if (publisher && developers.some(dev => !publisher.developerIds.includes(dev))) {
      add('developerIds', 'Разработчики не сотрудничают с выбранным издателем');
    }
    if (typeof input.sku === 'string' && database.unique('games', 'sku', input.sku, id)) {
      add('sku', 'Игра с таким артикулом уже существует');
    }
  } else if (kind === 'developers') {
    text('name', 'название студии');
    text('country', 'страну', 2, 80);
    text('description', 'описание', 2, 1000);
    number('foundedYear', 'год основания', 1800, currentYear);
    url('website');
  } else if (kind === 'genres') {
    text('name', 'название жанра', 2, 80);
    text('description', 'описание', 2, 500);
  } else if (kind === 'publishers') {
    text('name', 'название издателя');
    text('country', 'страну', 2, 80);
    number('foundedYear', 'год основания', 1800, currentYear);
    email('email');
    url('website');
    const developers = ids('developerIds', 'студии-партнёры', 'developers');
    if (id > 0) {
      const used = database.all('games').filter(game => game.publisherId === id)
        .flatMap(game => game.developerIds);
      if (used.some(dev => !developers.includes(dev))) {
        add('developerIds', 'Нельзя убрать разработчика, связанного с играми издателя');
      }
    }
  } else if (kind === 'players') {
    text('fullName', 'имя игрока');
    text('username', 'никнейм', 2, 40);
    email('email');
    const profile = input.profile;
    if (!profile || typeof profile !== 'object' || Array.isArray(profile)) {
      add('profile', 'Заполните профиль игрока');
    } else {
      const original = input;
      input = profile;
      text('country', 'страну', 2, 80);
      text('favoritePlatform', 'любимую платформу', 2, 40);
      text('bio', 'информацию о себе', 2, 500);
      const date = new Date(profile.registrationDate);
      if (typeof profile.registrationDate !== 'string' ||
          !/^\d{4}-\d{2}-\d{2}/.test(profile.registrationDate) ||
          Number.isNaN(date.getTime()) || date > new Date()) {
        add('registrationDate', 'Укажите корректную дату регистрации');
      }
      input = original;
    }
    if (typeof input.email === 'string' &&
        database.unique('players', 'email', input.email, id)) {
      add('email', 'Игрок с такой электронной почтой уже существует');
    }
  }
  if (Object.keys(errors).length) throw new HttpError(422, 'Ошибка валидации', errors);
}

module.exports = { HttpError, validate };
