# PostgreSQL bersama

Container PostgreSQL 17 yang bisa dipakai beberapa aplikasi sekaligus.

## Menjalankan

```bash
cp .env.example .env      # lalu isi POSTGRES_PASSWORD
docker compose up -d
```

Ini membuat network `db_network`. Aplikasi yang ingin memakai database ini
bergabung ke network tersebut (sebagai `external`) dan terhubung ke host `postgres`, port `5432`.

## Menambah database untuk aplikasi baru

Satu aplikasi = satu user + satu database:

```bash
docker exec -it postgres psql -U postgres -c "CREATE USER namaapp WITH PASSWORD 'password-app';"
docker exec -it postgres psql -U postgres -c "CREATE DATABASE namaapp OWNER namaapp;"
```

## Backup

```bash
docker exec postgres pg_dump -U postgres --no-owner --no-privileges namaapp > namaapp-$(date +%Y%m%d).sql
```
