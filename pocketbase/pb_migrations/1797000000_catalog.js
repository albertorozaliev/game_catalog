// PocketBase 0.40.6: schema, relations and access rules. No custom API handlers.
migrate((app) => {
 const definitions = [
  {
    "name": "users",
    "type": "auth",
    "fields": [
      {
        "name": "name",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "role",
        "type": "select",
        "values": [
          "user",
          "worker",
          "admin"
        ],
        "maxSelect": 1,
        "required": true
      }
    ],
    "listRule": "@request.auth.role = \"admin\"",
    "viewRule": "@request.auth.role = \"admin\" || id = @request.auth.id",
    "createRule": "@request.body.role = \"user\" && @request.body.verified:isset = false",
    "updateRule": "@request.auth.role = \"admin\" && id != @request.auth.id",
    "deleteRule": null,
    "manageRule": null,
    "passwordAuth": {
      "enabled": true,
      "identityFields": [
        "email"
      ]
    },
    "authToken": {
      "duration": 3600
    }
  },
  {
    "name": "developers",
    "type": "base",
    "fields": [
      {
        "name": "name",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "country",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "foundedYear",
        "type": "number",
        "min": 1900,
        "max": 2100,
        "onlyInt": true
      },
      {
        "name": "website",
        "type": "url"
      },
      {
        "name": "description",
        "type": "text",
        "required": false,
        "max": 5000
      },
      {
        "name": "deletedAt",
        "type": "date"
      }
    ],
    "indexes": [],
    "listRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "viewRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "createRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (@request.body.deletedAt:isset = false || @request.body.deletedAt = \"\")",
    "updateRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "deleteRule": "@request.auth.role = \"admin\""
  },
  {
    "name": "genres",
    "type": "base",
    "fields": [
      {
        "name": "name",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "description",
        "type": "text",
        "required": false,
        "max": 5000
      },
      {
        "name": "deletedAt",
        "type": "date"
      }
    ],
    "indexes": [],
    "listRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "viewRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "createRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (@request.body.deletedAt:isset = false || @request.body.deletedAt = \"\")",
    "updateRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "deleteRule": "@request.auth.role = \"admin\""
  },
  {
    "name": "publishers",
    "type": "base",
    "fields": [
      {
        "name": "name",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "country",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "foundedYear",
        "type": "number",
        "min": 1900,
        "max": 2100,
        "onlyInt": true
      },
      {
        "name": "email",
        "type": "email",
        "required": true
      },
      {
        "name": "website",
        "type": "url"
      },
      {
        "name": "developerIds",
        "type": "relation",
        "collectionId": "developers",
        "maxSelect": 100,
        "required": true,
        "cascadeDelete": false
      },
      {
        "name": "deletedAt",
        "type": "date"
      }
    ],
    "indexes": [],
    "listRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "viewRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "createRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (@request.body.deletedAt:isset = false || @request.body.deletedAt = \"\")",
    "updateRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "deleteRule": "@request.auth.role = \"admin\""
  },
  {
    "name": "games",
    "type": "base",
    "fields": [
      {
        "name": "title",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "sku",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "description",
        "type": "text",
        "required": true,
        "max": 10000
      },
      {
        "name": "platform",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "releaseYear",
        "type": "number",
        "min": 1950,
        "max": 2100,
        "onlyInt": true
      },
      {
        "name": "price",
        "type": "number",
        "min": 0,
        "max": null,
        "onlyInt": false
      },
      {
        "name": "rating",
        "type": "number",
        "min": 0,
        "max": 10,
        "onlyInt": false
      },
      {
        "name": "ageRating",
        "type": "number",
        "min": 0,
        "max": 18,
        "onlyInt": true
      },
      {
        "name": "publisherId",
        "type": "relation",
        "collectionId": "publishers",
        "maxSelect": 1,
        "required": true,
        "cascadeDelete": false
      },
      {
        "name": "developerIds",
        "type": "relation",
        "collectionId": "developers",
        "maxSelect": 100,
        "required": true,
        "cascadeDelete": false
      },
      {
        "name": "genreIds",
        "type": "relation",
        "collectionId": "genres",
        "maxSelect": 100,
        "required": true,
        "cascadeDelete": false
      },
      {
        "name": "imageUrl",
        "type": "url"
      },
      {
        "name": "copiesTotal",
        "type": "number",
        "min": 0,
        "max": null,
        "onlyInt": true
      },
      {
        "name": "copiesAvailable",
        "type": "number",
        "min": 0,
        "max": null,
        "onlyInt": true
      },
      {
        "name": "deletedAt",
        "type": "date"
      }
    ],
    "indexes": [
      "CREATE UNIQUE INDEX idx_games_sku ON games (lower(sku))"
    ],
    "listRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "viewRule": "@request.auth.id != \"\" && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "createRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (@request.body.deletedAt:isset = false || @request.body.deletedAt = \"\")",
    "updateRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "deleteRule": "@request.auth.role = \"admin\""
  },
  {
    "name": "players",
    "type": "base",
    "fields": [
      {
        "name": "fullName",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "username",
        "type": "text",
        "required": true,
        "max": 200
      },
      {
        "name": "email",
        "type": "email",
        "required": true
      },
      {
        "name": "profile",
        "type": "json",
        "required": true,
        "maxSize": 10000
      },
      {
        "name": "deletedAt",
        "type": "date"
      }
    ],
    "indexes": [
      "CREATE UNIQUE INDEX idx_players_email ON players (lower(email))"
    ],
    "listRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "viewRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "createRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (@request.body.deletedAt:isset = false || @request.body.deletedAt = \"\")",
    "updateRule": "(@request.auth.role = \"admin\" || @request.auth.role = \"worker\") && (deletedAt = \"\" || @request.auth.role = \"admin\")",
    "deleteRule": "@request.auth.role = \"admin\""
  }
];
 for (const def of definitions) {
   for (const field of def.fields) {
     if (field.type === 'relation') field.collectionId = app.findCollectionByNameOrId(field.collectionId).id;
   }
   let collection;
   if (def.name === 'users') {
     collection = app.findCollectionByNameOrId('users');
     for (const field of def.fields) collection.fields.add(field.type === 'text' ? new TextField(field) : new SelectField(field));
     for (const key in def) if (!['fields','name','type'].includes(key)) collection[key]=def[key];
   } else { collection = new Collection(def); }
   app.save(collection);
 }
 const admin = '@request.auth.role = "admin"';
 app.save(new Collection({name:'statistics',type:'view',listRule:admin,viewRule:admin,viewQuery: `SELECT 'catalogstats001' AS id, (SELECT count(*) FROM users) AS users, (SELECT count(*) FROM games WHERE deletedAt = '') AS games, (SELECT count(*) FROM developers WHERE deletedAt = '') AS developers, (SELECT count(*) FROM genres WHERE deletedAt = '') AS genres, (SELECT count(*) FROM publishers WHERE deletedAt = '') AS publishers, (SELECT count(*) FROM players WHERE deletedAt = '') AS players`}));
 const settings = app.settings();
 settings.batch.enabled = true; settings.batch.maxRequests = 1000;
 app.save(settings);
 // Database constraints also cover direct REST calls and concurrent updates.
 app.db().newQuery(`CREATE TRIGGER games_stock_insert BEFORE INSERT ON games WHEN NEW.copiesAvailable > NEW.copiesTotal BEGIN SELECT RAISE(ABORT, 'Available copies exceed total'); END`).execute();
 app.db().newQuery(`CREATE TRIGGER games_stock_update BEFORE UPDATE ON games WHEN NEW.copiesAvailable > NEW.copiesTotal BEGIN SELECT RAISE(ABORT, 'Available copies exceed total'); END`).execute();
});

