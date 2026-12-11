// Optional demonstration data. Disabled unless PB_SEED_DEMO=true.
migrate((app) => {
 if ($os.getenv('PB_SEED_DEMO') !== 'true') return;
 const seed = {
  "games": [
    {
      "id": "000000000000001",
      "title": "The Witcher 3",
      "platform": "PC",
      "releaseYear": 2015,
      "price": 29.99,
      "rating": 9.8,
      "sku": "GC-0001",
      "description": "The Witcher 3 — игра жанра RPG.",
      "ageRating": 12,
      "publisherId": "000000000000001",
      "developerIds": [
        "000000000000001",
        "000000000000009"
      ],
      "genreIds": [
        "000000000000001",
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 105,
      "copiesAvailable": 73,
      "deletedAt": ""
    },
    {
      "id": "000000000000002",
      "title": "Cyberpunk 2077",
      "platform": "PC",
      "releaseYear": 2020,
      "price": 39.99,
      "rating": 8.5,
      "sku": "GC-0002",
      "description": "Cyberpunk 2077 — игра жанра RPG.",
      "ageRating": 12,
      "publisherId": "000000000000001",
      "developerIds": [
        "000000000000001"
      ],
      "genreIds": [
        "000000000000001"
      ],
      "imageUrl": "",
      "copiesTotal": 110,
      "copiesAvailable": 76,
      "deletedAt": ""
    },
    {
      "id": "000000000000003",
      "title": "Minecraft",
      "platform": "PC",
      "releaseYear": 2011,
      "price": 26.95,
      "rating": 9.5,
      "sku": "GC-0003",
      "description": "Minecraft — игра жанра Sandbox.",
      "ageRating": 12,
      "publisherId": "000000000000002",
      "developerIds": [
        "000000000000002"
      ],
      "genreIds": [
        "000000000000005",
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 115,
      "copiesAvailable": 79,
      "deletedAt": ""
    },
    {
      "id": "000000000000004",
      "title": "Grand Theft Auto V",
      "platform": "PC",
      "releaseYear": 2013,
      "price": 29.99,
      "rating": 9.2,
      "sku": "GC-0004",
      "description": "Grand Theft Auto V — игра жанра Action.",
      "ageRating": 12,
      "publisherId": "000000000000003",
      "developerIds": [
        "000000000000003"
      ],
      "genreIds": [
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 120,
      "copiesAvailable": 82,
      "deletedAt": ""
    },
    {
      "id": "000000000000005",
      "title": "Red Dead Redemption 2",
      "platform": "PC",
      "releaseYear": 2018,
      "price": 39.99,
      "rating": 9.7,
      "sku": "GC-0005",
      "description": "Red Dead Redemption 2 — игра жанра Action.",
      "ageRating": 12,
      "publisherId": "000000000000003",
      "developerIds": [
        "000000000000003"
      ],
      "genreIds": [
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 125,
      "copiesAvailable": 85,
      "deletedAt": ""
    },
    {
      "id": "000000000000006",
      "title": "The Last of Us",
      "platform": "PS5",
      "releaseYear": 2022,
      "price": 49.99,
      "rating": 9.1,
      "sku": "GC-0006",
      "description": "The Last of Us — игра жанра Adventure.",
      "ageRating": 12,
      "publisherId": "000000000000004",
      "developerIds": [
        "000000000000004"
      ],
      "genreIds": [
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 130,
      "copiesAvailable": 88,
      "deletedAt": ""
    },
    {
      "id": "000000000000007",
      "title": "God of War",
      "platform": "PC",
      "releaseYear": 2018,
      "price": 39.99,
      "rating": 9.6,
      "sku": "GC-0007",
      "description": "God of War — игра жанра Action.",
      "ageRating": 12,
      "publisherId": "000000000000005",
      "developerIds": [
        "000000000000005"
      ],
      "genreIds": [
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 135,
      "copiesAvailable": 91,
      "deletedAt": ""
    },
    {
      "id": "000000000000008",
      "title": "Horizon Zero Dawn",
      "platform": "PC",
      "releaseYear": 2017,
      "price": 29.99,
      "rating": 8.9,
      "sku": "GC-0008",
      "description": "Horizon Zero Dawn — игра жанра Adventure.",
      "ageRating": 12,
      "publisherId": "000000000000005",
      "developerIds": [
        "000000000000006"
      ],
      "genreIds": [
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 140,
      "copiesAvailable": 94,
      "deletedAt": ""
    },
    {
      "id": "000000000000009",
      "title": "Death Stranding",
      "platform": "PC",
      "releaseYear": 2019,
      "price": 39.99,
      "rating": 8.4,
      "sku": "GC-0009",
      "description": "Death Stranding — игра жанра Adventure.",
      "ageRating": 12,
      "publisherId": "000000000000006",
      "developerIds": [
        "000000000000007"
      ],
      "genreIds": [
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 145,
      "copiesAvailable": 97,
      "deletedAt": ""
    },
    {
      "id": "000000000000010",
      "title": "Resident Evil 4",
      "platform": "PS5",
      "releaseYear": 2023,
      "price": 49.99,
      "rating": 9.3,
      "sku": "GC-0010",
      "description": "Resident Evil 4 — игра жанра Horror.",
      "ageRating": 18,
      "publisherId": "000000000000006",
      "developerIds": [
        "000000000000008"
      ],
      "genreIds": [
        "000000000000004"
      ],
      "imageUrl": "",
      "copiesTotal": 150,
      "copiesAvailable": 100,
      "deletedAt": ""
    },
    {
      "id": "000000000000011",
      "title": "The Witcher 2",
      "platform": "PC",
      "releaseYear": 2011,
      "price": 19.99,
      "rating": 8.7,
      "sku": "GC-0011",
      "description": "The Witcher 2 — игра жанра RPG.",
      "ageRating": 12,
      "publisherId": "000000000000001",
      "developerIds": [
        "000000000000001"
      ],
      "genreIds": [
        "000000000000001"
      ],
      "imageUrl": "",
      "copiesTotal": 155,
      "copiesAvailable": 103,
      "deletedAt": ""
    },
    {
      "id": "000000000000012",
      "title": "Minecraft Dungeons",
      "platform": "PC",
      "releaseYear": 2020,
      "price": 19.99,
      "rating": 7.8,
      "sku": "GC-0012",
      "description": "Minecraft Dungeons — игра жанра Adventure.",
      "ageRating": 12,
      "publisherId": "000000000000002",
      "developerIds": [
        "000000000000002"
      ],
      "genreIds": [
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 160,
      "copiesAvailable": 106,
      "deletedAt": ""
    },
    {
      "id": "000000000000013",
      "title": "Bully",
      "platform": "PC",
      "releaseYear": 2006,
      "price": 14.99,
      "rating": 8.2,
      "sku": "GC-0013",
      "description": "Bully — игра жанра Action.",
      "ageRating": 12,
      "publisherId": "000000000000003",
      "developerIds": [
        "000000000000003"
      ],
      "genreIds": [
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 165,
      "copiesAvailable": 109,
      "deletedAt": ""
    },
    {
      "id": "000000000000014",
      "title": "Uncharted 4",
      "platform": "PS5",
      "releaseYear": 2016,
      "price": 29.99,
      "rating": 9.4,
      "sku": "GC-0014",
      "description": "Uncharted 4 — игра жанра Adventure.",
      "ageRating": 12,
      "publisherId": "000000000000004",
      "developerIds": [
        "000000000000004"
      ],
      "genreIds": [
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 170,
      "copiesAvailable": 112,
      "deletedAt": ""
    },
    {
      "id": "000000000000015",
      "title": "Ghost of Sparta",
      "platform": "PS5",
      "releaseYear": 2010,
      "price": 19.99,
      "rating": 8.6,
      "sku": "GC-0015",
      "description": "Ghost of Sparta — игра жанра Action.",
      "ageRating": 12,
      "publisherId": "000000000000005",
      "developerIds": [
        "000000000000005"
      ],
      "genreIds": [
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 175,
      "copiesAvailable": 115,
      "deletedAt": ""
    },
    {
      "id": "000000000000016",
      "title": "Horizon Forbidden West",
      "platform": "PS5",
      "releaseYear": 2022,
      "price": 49.99,
      "rating": 9,
      "sku": "GC-0016",
      "description": "Horizon Forbidden West — игра жанра Adventure.",
      "ageRating": 12,
      "publisherId": "000000000000005",
      "developerIds": [
        "000000000000006"
      ],
      "genreIds": [
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 180,
      "copiesAvailable": 118,
      "deletedAt": ""
    },
    {
      "id": "000000000000017",
      "title": "Death Stranding 2",
      "platform": "PS5",
      "releaseYear": 2025,
      "price": 59.99,
      "rating": 8.8,
      "sku": "GC-0017",
      "description": "Death Stranding 2 — игра жанра Adventure.",
      "ageRating": 12,
      "publisherId": "000000000000006",
      "developerIds": [
        "000000000000007"
      ],
      "genreIds": [
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 185,
      "copiesAvailable": 121,
      "deletedAt": ""
    },
    {
      "id": "000000000000018",
      "title": "Resident Evil Village",
      "platform": "PC",
      "releaseYear": 2021,
      "price": 39.99,
      "rating": 8.9,
      "sku": "GC-0018",
      "description": "Resident Evil Village — игра жанра Horror.",
      "ageRating": 18,
      "publisherId": "000000000000006",
      "developerIds": [
        "000000000000008"
      ],
      "genreIds": [
        "000000000000004"
      ],
      "imageUrl": "",
      "copiesTotal": 190,
      "copiesAvailable": 124,
      "deletedAt": ""
    },
    {
      "id": "000000000000019",
      "title": "Resident Evil 7",
      "platform": "PC",
      "releaseYear": 2017,
      "price": 19.99,
      "rating": 8.5,
      "sku": "GC-0019",
      "description": "Resident Evil 7 — игра жанра Horror.",
      "ageRating": 18,
      "publisherId": "000000000000006",
      "developerIds": [
        "000000000000008"
      ],
      "genreIds": [
        "000000000000004"
      ],
      "imageUrl": "",
      "copiesTotal": 195,
      "copiesAvailable": 127,
      "deletedAt": ""
    },
    {
      "id": "000000000000020",
      "title": "Grand Theft Auto IV",
      "platform": "PC",
      "releaseYear": 2008,
      "price": 19.99,
      "rating": 8.8,
      "sku": "GC-0020",
      "description": "Grand Theft Auto IV — игра жанра Action.",
      "ageRating": 12,
      "publisherId": "000000000000003",
      "developerIds": [
        "000000000000003"
      ],
      "genreIds": [
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 200,
      "copiesAvailable": 130,
      "deletedAt": ""
    },
    {
      "id": "000000000000021",
      "title": "Elden Ring",
      "platform": "PC",
      "releaseYear": 2022,
      "price": 59.99,
      "rating": 9.7,
      "sku": "GC-0021",
      "description": "Ролевая игра в открытом мире",
      "ageRating": 16,
      "publisherId": "000000000000006",
      "developerIds": [
        "000000000000010",
        "000000000000008"
      ],
      "genreIds": [
        "000000000000001",
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 300,
      "copiesAvailable": 142,
      "deletedAt": ""
    },
    {
      "id": "000000000000022",
      "title": "Sekiro",
      "platform": "PC",
      "releaseYear": 2019,
      "price": 49.99,
      "rating": 9.3,
      "sku": "GC-0022",
      "description": "Приключенческий экшен",
      "ageRating": 18,
      "publisherId": "000000000000006",
      "developerIds": [
        "000000000000010"
      ],
      "genreIds": [
        "000000000000002",
        "000000000000003"
      ],
      "imageUrl": "",
      "copiesTotal": 220,
      "copiesAvailable": 84,
      "deletedAt": ""
    },
    {
      "id": "000000000000023",
      "title": "Minecraft Legends",
      "platform": "PC",
      "releaseYear": 2023,
      "price": 39.99,
      "rating": 7.1,
      "sku": "GC-0023",
      "description": "Стратегия во вселенной Minecraft",
      "ageRating": 7,
      "publisherId": "000000000000002",
      "developerIds": [
        "000000000000002"
      ],
      "genreIds": [
        "000000000000005",
        "000000000000006"
      ],
      "imageUrl": "",
      "copiesTotal": 180,
      "copiesAvailable": 90,
      "deletedAt": ""
    },
    {
      "id": "000000000000024",
      "title": "Gran Turismo 7",
      "platform": "PS5",
      "releaseYear": 2022,
      "price": 59.99,
      "rating": 8.5,
      "sku": "GC-0024",
      "description": "Симулятор автогонок",
      "ageRating": 3,
      "publisherId": "000000000000005",
      "developerIds": [
        "000000000000005"
      ],
      "genreIds": [
        "000000000000007"
      ],
      "imageUrl": "",
      "copiesTotal": 150,
      "copiesAvailable": 68,
      "deletedAt": ""
    },
    {
      "id": "000000000000025",
      "title": "The Last of Us Part II",
      "platform": "PS5",
      "releaseYear": 2020,
      "price": 49.99,
      "rating": 9.4,
      "sku": "GC-0025",
      "description": "Приключенческая игра",
      "ageRating": 18,
      "publisherId": "000000000000004",
      "developerIds": [
        "000000000000004"
      ],
      "genreIds": [
        "000000000000003",
        "000000000000002"
      ],
      "imageUrl": "",
      "copiesTotal": 240,
      "copiesAvailable": 115,
      "deletedAt": ""
    }
  ],
  "developers": [
    {
      "id": "000000000000001",
      "name": "CD Projekt Red",
      "country": "Poland",
      "foundedYear": 1994,
      "website": "https://www.cdprojekt.com",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000002",
      "name": "Mojang Studios",
      "country": "Sweden",
      "foundedYear": 2009,
      "website": "https://www.minecraft.net",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000003",
      "name": "Rockstar Games",
      "country": "USA",
      "foundedYear": 1998,
      "website": "https://www.rockstargames.com",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000004",
      "name": "Naughty Dog",
      "country": "USA",
      "foundedYear": 1984,
      "website": "https://www.naughtydog.com",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000005",
      "name": "Santa Monica Studio",
      "country": "USA",
      "foundedYear": 1999,
      "website": "https://sms.playstation.com",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000006",
      "name": "Guerrilla Games",
      "country": "Netherlands",
      "foundedYear": 2000,
      "website": "https://www.guerrilla-games.com",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000007",
      "name": "Kojima Productions",
      "country": "Japan",
      "foundedYear": 2015,
      "website": "https://www.kojimaproductions.jp",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000008",
      "name": "Capcom",
      "country": "Japan",
      "foundedYear": 1979,
      "website": "https://www.capcom.com",
      "description": "",
      "deletedAt": ""
    },
    {
      "id": "000000000000009",
      "name": "CD Projekt",
      "country": "Poland",
      "foundedYear": 1994,
      "website": "https://www.cdprojekt.com",
      "description": "Издательская и игровая студия",
      "deletedAt": ""
    },
    {
      "id": "000000000000010",
      "name": "FromSoftware",
      "country": "Japan",
      "foundedYear": 1986,
      "website": "https://www.fromsoftware.jp",
      "description": "Разработчик ролевых игр",
      "deletedAt": ""
    }
  ],
  "genres": [
    {
      "id": "000000000000001",
      "name": "RPG",
      "description": "Ролевые игры",
      "deletedAt": ""
    },
    {
      "id": "000000000000002",
      "name": "Action",
      "description": "Экшен",
      "deletedAt": ""
    },
    {
      "id": "000000000000003",
      "name": "Adventure",
      "description": "Приключения",
      "deletedAt": ""
    },
    {
      "id": "000000000000004",
      "name": "Horror",
      "description": "Ужасы",
      "deletedAt": ""
    },
    {
      "id": "000000000000005",
      "name": "Sandbox",
      "description": "Песочницы",
      "deletedAt": ""
    },
    {
      "id": "000000000000006",
      "name": "Strategy",
      "description": "Стратегии",
      "deletedAt": ""
    },
    {
      "id": "000000000000007",
      "name": "Simulation",
      "description": "Симуляторы",
      "deletedAt": ""
    },
    {
      "id": "000000000000008",
      "name": "Indie",
      "description": "Независимые игры",
      "deletedAt": ""
    }
  ],
  "publishers": [
    {
      "id": "000000000000001",
      "name": "CD Projekt",
      "country": "Poland",
      "foundedYear": 1994,
      "email": "contact@cdprojekt.com",
      "website": "https://www.cdprojekt.com",
      "developerIds": [
        "000000000000001",
        "000000000000009"
      ],
      "deletedAt": ""
    },
    {
      "id": "000000000000002",
      "name": "Xbox Game Studios",
      "country": "USA",
      "foundedYear": 2000,
      "email": "contact@xbox.com",
      "website": "https://www.xbox.com",
      "developerIds": [
        "000000000000002"
      ],
      "deletedAt": ""
    },
    {
      "id": "000000000000003",
      "name": "Rockstar Games",
      "country": "USA",
      "foundedYear": 1998,
      "email": "contact@rockstargames.com",
      "website": "https://www.rockstargames.com",
      "developerIds": [
        "000000000000003"
      ],
      "deletedAt": ""
    },
    {
      "id": "000000000000004",
      "name": "Sony Interactive Entertainment",
      "country": "Japan",
      "foundedYear": 1993,
      "email": "contact@playstation.com",
      "website": "https://www.playstation.com",
      "developerIds": [
        "000000000000004",
        "000000000000005"
      ],
      "deletedAt": ""
    },
    {
      "id": "000000000000005",
      "name": "PlayStation Studios",
      "country": "USA",
      "foundedYear": 2005,
      "email": "studios@playstation.com",
      "website": "https://www.playstation.com",
      "developerIds": [
        "000000000000005",
        "000000000000006"
      ],
      "deletedAt": ""
    },
    {
      "id": "000000000000006",
      "name": "Capcom",
      "country": "Japan",
      "foundedYear": 1979,
      "email": "contact@capcom.com",
      "website": "https://www.capcom.com",
      "developerIds": [
        "000000000000007",
        "000000000000008",
        "000000000000010"
      ],
      "deletedAt": ""
    }
  ],
  "players": [
    {
      "id": "000000000000001",
      "fullName": "Игрок 1",
      "username": "player1",
      "email": "player1@example.com",
      "profile": {
        "id": "000000000000001",
        "playerId": "000000000000001",
        "country": "Россия",
        "favoritePlatform": "PC",
        "registrationDate": "2020-01-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр RPG."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000002",
      "fullName": "Игрок 2",
      "username": "player2",
      "email": "player2@example.com",
      "profile": {
        "id": "000000000000002",
        "playerId": "000000000000002",
        "country": "Польша",
        "favoritePlatform": "PS5",
        "registrationDate": "2021-02-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Action."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000003",
      "fullName": "Игрок 3",
      "username": "player3",
      "email": "player3@example.com",
      "profile": {
        "id": "000000000000003",
        "playerId": "000000000000003",
        "country": "Япония",
        "favoritePlatform": "PC",
        "registrationDate": "2022-03-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Adventure."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000004",
      "fullName": "Игрок 4",
      "username": "player4",
      "email": "player4@example.com",
      "profile": {
        "id": "000000000000004",
        "playerId": "000000000000004",
        "country": "США",
        "favoritePlatform": "PS5",
        "registrationDate": "2023-04-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Horror."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000005",
      "fullName": "Игрок 5",
      "username": "player5",
      "email": "player5@example.com",
      "profile": {
        "id": "000000000000005",
        "playerId": "000000000000005",
        "country": "Россия",
        "favoritePlatform": "PC",
        "registrationDate": "2024-05-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Sandbox."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000006",
      "fullName": "Игрок 6",
      "username": "player6",
      "email": "player6@example.com",
      "profile": {
        "id": "000000000000006",
        "playerId": "000000000000006",
        "country": "Польша",
        "favoritePlatform": "PS5",
        "registrationDate": "2020-06-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Strategy."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000007",
      "fullName": "Игрок 7",
      "username": "player7",
      "email": "player7@example.com",
      "profile": {
        "id": "000000000000007",
        "playerId": "000000000000007",
        "country": "Япония",
        "favoritePlatform": "PC",
        "registrationDate": "2021-07-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Simulation."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000008",
      "fullName": "Игрок 8",
      "username": "player8",
      "email": "player8@example.com",
      "profile": {
        "id": "000000000000008",
        "playerId": "000000000000008",
        "country": "США",
        "favoritePlatform": "PS5",
        "registrationDate": "2022-08-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Indie."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000009",
      "fullName": "Игрок 9",
      "username": "player9",
      "email": "player9@example.com",
      "profile": {
        "id": "000000000000009",
        "playerId": "000000000000009",
        "country": "Россия",
        "favoritePlatform": "PC",
        "registrationDate": "2023-09-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр RPG."
      },
      "deletedAt": ""
    },
    {
      "id": "000000000000010",
      "fullName": "Игрок 10",
      "username": "player10",
      "email": "player10@example.com",
      "profile": {
        "id": "000000000000010",
        "playerId": "000000000000010",
        "country": "Польша",
        "favoritePlatform": "PS5",
        "registrationDate": "2024-10-10T00:00:00.000",
        "bio": "Любит компьютерные игры и жанр Action."
      },
      "deletedAt": ""
    }
  ]
};
 for(const name of ['developers','genres','publishers','games','players']) {
  const collection=app.findCollectionByNameOrId(name);
  for(const item of seed[name]) { const record=new Record(collection); for(const key in item)record.set(key,item[key]); app.save(record); }
 }
 const collection=app.findCollectionByNameOrId('users');
 for(const role of ['admin','worker','user']) { const record=new Record(collection);record.set('name',role);record.set('email',role+'@example.com');record.set('emailVisibility',true);record.set('role',role);record.set('password',role[0].toUpperCase()+role.slice(1)+'123!');app.save(record); }
});
