# import/

Put your database dump here: `.sql`, `.sql.gz` or `.zip`.

On the first `docker compose up -d`, `db-init` imports the newest file in this folder,
but only while the database is still empty. After that, files here are ignored. When this
folder has no dump, it downloads the starter database instead (`DB_SHARE_REPO` in `.env`).

Everything in this folder except this README is gitignored. A dump contains accounts and
password hashes, so never commit or share it.
