# CampusConnect Database

Version-controlled SQL Server assets for the `CampusConnectDB` database.
**Read this before touching any database.**

## Layout

| Path | Purpose |
|------|---------|
| `Source/CampusConnectDB_Original.sql` | Genuine initial-install script (historical **v0.0.0**). Creates the database, all 26 tables, keys, indexes and the original seed set. **Preserve unchanged.** |
| `Snapshots/CampusConnectDB_Current_2026-12-13.sql` | **Current fresh-install baseline.** Schema-only export of the verified live database on 2026-12-13: all 29 tables (including `Posts.Category` and the `002_Messaging` tables), with every PK/FK/unique/check/default/index. Contains no logins, credentials or data. This is the script to use for a new development database. |
| `Seeds/ReferenceData.sql` | Idempotent reference-data inserts (1 university, 3 roles, 8 departments, 7 marketplace categories, 10 skills) with verified IDs. Never deletes or updates existing rows. |
| `../CampusConnect.API/Database/Scripts/` | Numbered migration artifacts (`001_CommunityPostCategories.sql` + rollback, historical and preserved unchanged; `002_Messaging.sql` + rollback, applied to the development database on 2026-12-13; `003_PostImages.sql` + rollback, applied to the development database on 2026-12-13 and verified live). See the upgrade-path warning below. |
| `Docs/MigrationLog.md` | What is known, what is unknown, and when the baseline was captured. |
| `Docs/CurrentState.md` | Verified live-schema summary and differences from the original script. |

## Fresh development database setup

Prerequisites: SQL Server 2016 or later (the original script targets SQL Server 2016+).

1. Create an empty database named `CampusConnectDB` (the snapshot assumes it exists; the original script creates it).
2. Run the current baseline:
   ```sql
   -- in SSMS / sqlcmd against the new empty CampusConnectDB
   :r Snapshots/CampusConnectDB_Current_2026-12-13.sql
   ```
   (or open the file and execute it with `CampusConnectDB` selected).
3. Seed reference data:
   ```sql
   :r Seeds/ReferenceData.sql
   ```
4. Verify counts:
   ```sql
   SELECT (SELECT COUNT(*) FROM dbo.Universities)          AS Universities,           -- expect 1
          (SELECT COUNT(*) FROM dbo.Roles)                 AS Roles,                  -- expect 3
          (SELECT COUNT(*) FROM dbo.Departments)           AS Departments,            -- expect 8
          (SELECT COUNT(*) FROM dbo.MarketplaceCategories) AS MarketplaceCategories,  -- expect 7
          (SELECT COUNT(*) FROM dbo.Skills)                AS Skills;                 -- expect 10
   ```
5. Point the API at it via user secrets / environment (`ConnectionStrings:CampusConnectDb`). Never commit connection strings. See `docs/knowledge-base/09-running-and-testing.md`.

Alternative historical install: run `Source/CampusConnectDB_Original.sql` instead of the snapshot. The result is the v0.0.0 schema (no `Posts.Category`, 4 departments) and will **not** match the current application/EF model until `001_CommunityPostCategories` and the department additions are applied. Prefer the snapshot for new environments.

## Historical migrations and upgrade path — read carefully

- `001_CommunityPostCategories` (in `CampusConnect.API/Database/Scripts/`) is preserved **as a historical artifact**. Do not edit it to make it look consistent with the current snapshot.
- Verified facts (see `Docs/MigrationLog.md`): the `Posts.Category` column **is present** in the live database, while its companion index `IX_Posts_PostType_Category_CreatedAt` **is absent**. When/how this state arose is **unknown**; the historical upgrade path from the original script to the current schema is therefore **not fully reconstructed**.
- The four additional departments (MED, BBA, ELIT, MATH) are verified present in the live database; their provenance is **unknown** and no historical migration has been invented for them. They are captured only in the current snapshot + seed. (Number `002` was later used for the unrelated `002_Messaging` migration; it does not cover the departments.)
- `002_Messaging` adds `Conversations`, `ConversationParticipants` and `Messages` (see `Docs/MigrationLog.md`). Its rollback drops all three tables and therefore **all message data** — treat it as destructive. Existing databases at the 26-table baseline must apply `002_Messaging.sql` explicitly before deploying the messaging API.
- `003_PostImages` adds nullable `Posts.ImageUrl` for optional Community post images (see `Docs/MigrationLog.md`), applied to the development database on 2026-12-13. Other existing databases must apply it explicitly before deploying the post-image API version.
- **Existing databases:** do not blindly replay historical scripts. Always inspect the target database's actual state (tables/columns/indexes) and reconcile deliberately — e.g., add `Posts.Category` only if missing, and decide explicitly whether the filtered category index is wanted.

## Rule for all future schema changes

1. Every schema change requires a **numbered SQL migration** (`NNN_Description.sql` plus a rollback script) added alongside the code change — no direct, undocumented `ALTER TABLE` against shared databases.
2. Update `Docs/MigrationLog.md` in the same change (date, author, description, application status).
3. If a change alters the baseline shape, regenerate/refresh the `Snapshots/` baseline and note the new snapshot date in the log.
4. Migrations must be safe to reason about on databases in unknown intermediate states: guard with `IF EXISTS` / `IF NOT EXISTS` checks where practical, run in a transaction where the operation allows it, and never include secrets or real data.
5. The API does not run EF migrations automatically; applying scripts to a database is always an explicit, deliberate step.

## Related documentation

- `docs/knowledge-base/04-database-schema.md` — table-by-table schema reference derived from the EF model.
- `docs/knowledge-base/10-known-limitations.md` — known schema/API gaps.
- `AGENTS.md` — project rules (no schema changes without approval; hand-written SQL under `Database/Scripts/`).
