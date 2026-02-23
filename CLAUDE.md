# Database Conventions — Starting From Zero

## Migration Safety Rules
- After generating any migration, run `atlas migrate lint`. If lint returns warnings, fix the issues and re-lint until clean.
- Always use `CREATE INDEX CONCURRENTLY` on existing tables. Never use plain `CREATE INDEX` on a table that has data.
- Always add `NOT NULL` constraints with a `DEFAULT` value on existing tables. A bare `NOT NULL` on a populated table rewrites every row under a lock.
- Always set `lock_timeout = '2s'` before running DDL in production.
- Never use `ALTER TABLE ... ADD CONSTRAINT` without `NOT VALID` on existing tables. Validate in a separate transaction afterward.
- When dropping a column or table, deploy the code change that stops using it first. Drop the object in the next migration.

## Naming & Type Conventions
- Use `BIGINT GENERATED ALWAYS AS IDENTITY` for primary keys, not `SERIAL`.
- Use `TIMESTAMPTZ` for all timestamps, never `TIMESTAMP`.
- Use `TEXT` instead of `VARCHAR(n)`.
- Name indexes as `idx_{table}_{columns}`.

## Schema Management
- The desired schema state lives in `schema.sql`. Edit that file to make changes.
- Use `atlas schema apply` to diff and apply changes.
- Use `squawk` to verify migration safety before applying.
