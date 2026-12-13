# Migration Log — CampusConnectDB

Verified entries only. Where history is unknown, this log says so explicitly;
nothing here invents dates, authors or steps that cannot be evidenced.

## v0.0.0 — Original schema

- **Script:** `Database/Source/CampusConnectDB_Original.sql` (preserved unchanged)
- **Date/author:** Unknown (pre-dates the current repository state)
- **Shape:** SQL Server 2016+; database `CampusConnectDB`; **26 tables**;
  clustered single-column PKs (`IDENTITY(1,1)` on 25 tables; `StudentProfiles.UserID`
  is a shared PK/FK without identity); composite FKs
  `FK_Users_Department_University` and `FK_Complaints_Assignee_Department`;
  17 unique constraints; 32 check constraints; 42 `DF_*` defaults;
  13 non-unique indexes (including `INCLUDE` columns on
  `IX_Posts_CreatedAt` and `IX_MarketplaceListings_Category_Status`).
- **Original seed:** 1 university (`NU-NOW`), 3 roles, 4 departments
  (CS, ENG, MGT, LAW), 7 marketplace categories, 10 skills.
- **`Users.DepartmentID`:** `bigint NULL` in the original script. Nullability is
  **original design** (e.g., Administrator accounts need no department), **not**
  a later schema change. The EF configuration split (required in the scaffolded
  config, corrected to optional in `CampusConnectDbContext.Custom.cs`) is a code
  organization artifact; the database column was always nullable.

## CommunityPostCategories — historical migration `001`

- **Scripts (preserved unchanged):**
  `CampusConnect.API/Database/Scripts/001_CommunityPostCategories.sql` and
  `001_CommunityPostCategories.rollback.sql`
- **Intended effect:** add `Posts.Category nvarchar(20) NULL` and create the
  filtered index `IX_Posts_PostType_Category_CreatedAt`. The rollback drops only
  the index and deliberately keeps the column.
- **Verified current state (2026-12-13):**
  - `Posts.Category` column: **present** in the live database (`nvarchar(20) NULL`, no default).
  - `IX_Posts_PostType_Category_CreatedAt`: **absent** from the live database
    (only `PK_Posts` and `IX_Posts_CreatedAt` exist on `Posts`).
- **Application history:** **Unknown.** The evidence is consistent with
  "column step applied, index step not present afterwards", but whether the
  migration was rolled back, partially applied, or the index was later dropped
  manually cannot be established from the repository or catalogs. No date or
  operator is recorded. Treat the end state — not a guessed story — as fact.

## Additional departments — undocumented change

- **Verified current state (2026-12-13):** 8 departments exist, all `IsActive = 1`:
  - Original four: CS (1), ENG (2), MGT (3), LAW (4)
  - Additional four: MED Medical Sciences (5), BBA Business Administration (6),
    ELIT English Literature (7), MATH Mathematics (8)
- **Live usage at verification:** MED referenced by 2 users and 1 complaint;
  ELIT by 1 user; BBA and MATH by 0 users and 0 complaints. (Totals then:
  14 users — 7 with a department, 7 with `DepartmentID NULL` — and 6 complaints.)
- **Scripts:** none in the repository. No historical `002` migration has been
  fabricated for this change.
- **Provenance:** **Unknown** (date, author and method are not recorded anywhere
  in the repo). The rows are captured going forward in
  `Database/Snapshots/CampusConnectDB_Current_2026-12-13.sql` (schema) and
  `Database/Seeds/ReferenceData.sql` (data), because they are part of the
  verified current state — in particular MED and ELIT carry live references.

## v1.0.0 baseline — current-state snapshot (2026-12-13)

- **Snapshot:** `Database/Snapshots/CampusConnectDB_Current_2026-12-13.sql`
  (schema only; generated read-only via SMO against the verified development
  database; verified counts: 26 tables, 26 PKs, 39 FKs, 17 unique constraints,
  32 check constraints, 42 defaults, 13 non-unique indexes, 25 identity columns;
  `Posts.Category` included; `IX_Posts_PostType_Category_CreatedAt` excluded
  because it is absent live).
- **Seeds:** `Database/Seeds/ReferenceData.sql` (1 university, 3 roles,
  8 departments, 7 categories, 10 skills; idempotent; no deletes).
- **Status:** This snapshot + seed is the **fresh-install baseline** from
  2026-12-13 onward. The original script and migration `001` remain preserved
  as historical artifacts.
- **Historical upgrade path:** **Not fully reconstructed.** Existing databases
  must be reconciled state-aware (inspect actual objects first) rather than by
  replaying history blindly. See `Database/README.md`.

## Rules for future entries

- Add an entry for every numbered migration: date, author, description,
  files, rollback location, and verified application status per target database.
- Never backfill invented history. Record `Unknown` where evidence is missing.
- Refresh the `Snapshots/` baseline whenever the intended schema shape changes,
  and reference the new snapshot date here.
