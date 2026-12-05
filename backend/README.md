# backend — API Laravel de Kumpra

Laravel 13, PHP 8.3+, authentification Sanctum, API sous `/api/v1`.

## Démarrage local

```sh
cd backend
composer install
cp .env.example .env
php artisan key:generate
# créer la base MySQL 8 « kumpra » (utf8mb4) et renseigner DB_* dans .env
php artisan migrate
php artisan serve
```

Vérification : `GET http://localhost:8000/api/v1/health` renvoie `{"status":"ok"}`.

## Tests

```sh
php artisan test
```

Les tests utilisent SQLite en mémoire (voir `phpunit.xml`), MySQL n'est pas nécessaire pour les lancer.
