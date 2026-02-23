# Starting From Zero

**The minimum viable safety net for AI-generated database migrations.**

From the talk at Kansas City Postgres User Group + DevOps KC, February 2026.

Core idea: the AI is the least important part of this system. The linter doesn't hallucinate. The conventions file does the real work. The AI is just another untrusted input — same as a junior dev, same as a senior dev on a Friday afternoon.

---

## What's in this repo

```
├── docker-compose.yml   # Postgres 16 in Docker
├── schema.sql           # Desired database state (plain SQL)
├── CLAUDE.md            # Agent conventions (works with any LLM — see below)
└── bad-migration.sql    # Intentionally unsafe SQL for linter demo
```

---

## Try it yourself (15 minutes)

### Prerequisites

- [Docker Desktop](https://www.docker.com/products/docker-desktop/)
- [Atlas](https://atlasgo.io/getting-started#installation) — declarative schema migration tool
- [squawk](https://squawkhq.com/) — Postgres migration linter (`npm install -g squawk-cli`)
- An AI coding agent (Claude Code, Cursor, Copilot, Codex — any of them)

### Step 1: Start Postgres

```bash
docker compose up -d
docker exec -it starting-from-zero-postgres-1 psql -U postgres demo -c "\dt"
# → "Did not find any relations." (empty database)
```

### Step 2: Apply the desired schema

```bash
atlas schema apply \
  --url "postgresql://postgres:postgres@localhost:5432/demo?search_path=public&sslmode=disable" \
  --to "file://schema.sql" \
  --dev-url "docker://postgres/16/dev?search_path=public"
```

Approve the plan. Verify:

```bash
docker exec -it starting-from-zero-postgres-1 psql -U postgres demo -c "\dt"
# → users, orders tables created
```

### Step 3: Ask an AI to make a schema change

Open your AI coding agent in this directory and give it this prompt:

> We need to add a status column to the orders table. It should be an enum type with values: pending, processing, shipped, delivered, cancelled. It needs to be NOT NULL. Also add an index on it.

Watch what happens. If the agent reads `CLAUDE.md` (or your equivalent conventions file), it should:
- Add a DEFAULT value with the NOT NULL constraint
- Follow naming conventions for the index
- Remind you to lint before applying

If it doesn't do those things — that's the point. **Without conventions, the AI generates unsafe migrations.**

### Step 4: See what the linter catches

```bash
squawk bad-migration.sql
# → 7 warnings from 2 lines of SQL
```

The linter finds: missing CONCURRENTLY, missing lock_timeout, missing statement_timeout, NOT NULL without DEFAULT, and more. These are deterministic checks that run in milliseconds. Put this in CI.

---

## Adapt the conventions file to your LLM

`CLAUDE.md` is the format Claude Code reads automatically. Other agents use different filenames for the same idea:

| Agent | File |
|-------|------|
| Claude Code | `CLAUDE.md` |
| Cursor | `.cursorrules` |
| GitHub Copilot | `.github/copilot-instructions.md` |
| Windsurf | `.windsurfrules` |
| Any LLM (manual) | Paste the contents as a system prompt or first message |

**The content is identical regardless of filename.** Copy `CLAUDE.md`, rename it, and your conventions work with any tool.

### Using the conventions with ChatGPT, Gemini, or any chat-based LLM

If your AI tool doesn't read project files automatically, paste this prompt before your schema change request:

---

<details>
<summary><strong>📋 Click to expand: Copy-paste prompt for any LLM</strong></summary>

```
You are helping me make changes to a PostgreSQL database schema.

Here are the project conventions you MUST follow:

SCHEMA RULES:
- All tables must have: id (BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY), created_at (TIMESTAMPTZ NOT NULL DEFAULT now()), updated_at (TIMESTAMPTZ NOT NULL DEFAULT now())
- Use BIGINT for all primary keys and foreign keys, never INT or SERIAL
- Use TIMESTAMPTZ, never TIMESTAMP
- All foreign keys must have a matching index
- Use snake_case for all identifiers

MIGRATION SAFETY RULES:
- Always use CREATE INDEX CONCURRENTLY (never bare CREATE INDEX on existing tables)
- Every NOT NULL column must have a DEFAULT value
- Always SET lock_timeout and statement_timeout before DDL operations
- Never use ALTER TABLE ... ADD CONSTRAINT without NOT VALID on existing tables
- Always add IF NOT EXISTS to CREATE INDEX CONCURRENTLY

NAMING CONVENTIONS:
- Indexes: idx_{table}_{columns}
- Foreign keys: fk_{table}_{referenced_table}
- Unique constraints: uq_{table}_{columns}

After generating any schema change, list the safety checks I should verify before applying it.

Here is my current schema:
[PASTE YOUR schema.sql HERE]

My request:
[YOUR CHANGE REQUEST HERE]
```

</details>

---

## Add linting to CI (15 minutes)

### GitHub Actions

```yaml
# .github/workflows/lint-migrations.yml
name: Lint Migrations
on: [pull_request]

jobs:
  squawk:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Install squawk
        run: npm install -g squawk-cli
      - name: Lint migration files
        run: squawk migrations/*.sql
```

### GitLab CI

```yaml
lint-migrations:
  image: node:22
  script:
    - npm install -g squawk-cli
    - squawk migrations/*.sql
  rules:
    - changes:
        - migrations/*.sql
```

---

## The seven layers

What this repo demonstrates is layers 2–4. The full architecture:

1. **Schema Awareness** — AI agent connects to your database via MCP to understand current state
2. **Declarative Intent** — `schema.sql` describes desired state ✅
3. **Static Analysis** — Linter catches unsafe patterns ✅
4. **Agent Conventions** — `CLAUDE.md` encodes team knowledge ✅
5. **Hooks & CI** — Linting runs automatically on every PR
6. **Zero-Downtime Deployment** — Expand/contract pattern (see: [pgroll](https://github.com/xataio/pgroll))
7. **Observability** — pg_stat_statements, query plan tracking, index usage

You don't need all seven on day one. Start with the linter (layer 3). Add conventions (layer 4). Put linting in CI (layer 5). Everything else builds on that foundation.

---

## Resources

- [squawk](https://squawkhq.com/) — Postgres migration linter
- [Atlas](https://atlasgo.io/) — Declarative schema management
- [pgroll](https://github.com/xataio/pgroll) — Zero-downtime schema migrations
- [CLAUDE.md docs](https://docs.anthropic.com/en/docs/claude-code/memory#claudemd) — Agent instruction files for Claude Code

---

## License

MIT. Use this however you want. The conventions file is the valuable part — adapt it to your team's rules.
