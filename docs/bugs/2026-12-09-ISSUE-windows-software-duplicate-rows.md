# The same Windows software name can appear twice

**Status:** ✔️

### User decisions required

None.

### User reported

- 🔷 August appears twice. It is a service and an application.
- 🔷 Services cannot have their categories determined.
- 🔷 An Ignore is needed.
- 🔷 Write the duplicates report. Do not build Ignore with the category-footer change.
- 🔷 Services with the same name as programs are ignored.
- 🔷 The programs list is a downloadable audit, not a security audit.
- 🔷 Executable audits come later.
- 🔷 For this downloadable audit, remove those services.

### Success scenario

- Assets, Software, Windows shows one row for a name that is both an installed program and a service.
- That row is the program.
- One Windows machine's programs list does the same when that machine has both.
- A service whose name matches no installed program still appears.
- A program with no service of that name still appears once.
- The version spreadsheet leaves out a service on a machine that also has the program.
- Stored service rows stay in `programs`. This list does not delete them.

### Current behavior

- What you said
  - August is in the software list twice.
  - One row is the application.
  - The other row is the service.
  - The suggested reason is that a service cannot be categorized.
  - The suggested treatment is an Ignore category.
- Observable outcome
  - The list shows both rows.
- What you said next
  - A service with the same name as a program is ignored.
  - This list is the downloadable audit.
  - Executable audits wait.
  - Those duplicate services are removed from this list.

### Codebase observed behavior

- [`shared/OSQuery/Programs.vala`](../../shared/OSQuery/Programs.vala) loads services into `programs` with `source` `service` and `display_name` as `name`.

```sql
SELECT
    'service' AS source,
    display_name AS name,
    ...
FROM services
```

- The fleet list groups by `source` and `name`. An application and a service that share a display name stay two rows.

```sql
GROUP BY
    source,
    name
```

- One machine groups a `programs` row by certificate, version, and file hash when those are set. A `service` row groups by source and file hash. Anything else groups by source and name. The service key is not the application key.

```sql
GROUP BY
    CASE
        WHEN source = 'programs'
            AND signer_cert_sha256 != ''
            AND version != ''
            AND file_sha256 != ''
        THEN lower(signer_cert_sha256) || char(1) || version || char(1) || lower(file_sha256)
        WHEN source = 'service'
            AND file_sha256 != ''
        THEN source || char(1) || lower(file_sha256)
        ELSE source || char(1) || name
    END
```

- The category key is source, a newline, and name. Saving a category on one row does not save it on the other.

```sql
program_class.ref = programs.source || char(10) || programs.name
```

- [`controller/tab/Base.vala`](../../controller/tab/Base.vala) format `kind` reads `source`. The text `service` is the service icon. Any other source is the application icon.
- [`shared/OSQuery/ProgramClass.vala`](../../shared/OSQuery/ProgramClass.vala) ratings are none, System, Keep, Unknown, and Bad. There is no Ignore rating.
- Some signed Microsoft services are already left out of `list`. Other services remain.

### Debugging

#### Current debug output

None yet.

#### Debug code added (remove when complete)

None.

### Proposed fix

### ✔️ Phase 1 — leave the matching service out of the current lists

The stored service row stays. `Programs.list` with `since` zero, and `ProgramMatrix.matrix`, omit it when a live `source` `programs` row has the same name.

The fleet list matches any agent. One machine matches that agent. The spreadsheet matches that machine with `IN` on the agent id and the name.

`since` greater than zero is unchanged. The controller loads the lists with `since` zero.

#### Add

In both `since` zero queries in [`shared/OSQuery/Programs.vala`](../../shared/OSQuery/Programs.vala), after the Appx `NoExecutable` exclusion. The one-machine query uses `agent_id =` the requested id. The every-agent query uses `agent_id IN (SELECT id FROM agent)`.

```sql
AND NOT (
    source = 'service'
    AND lower(name) IN (
        SELECT
            lower(name)
        FROM
            programs
        WHERE
            deleted_dt = 0
        AND
            system_component != '1'
        AND
            source = 'programs'
        AND
            agent_id IN (SELECT id FROM agent)
    )
)
```

In [`shared/SQV/ProgramMatrix.vala`](../../shared/SQV/ProgramMatrix.vala), after the same Appx exclusion.

```sql
AND NOT (
    programs.source = 'service'
    AND (programs.agent_id, lower(programs.name)) IN (
        SELECT
            agent_id,
            lower(name)
        FROM
            programs
        WHERE
            deleted_dt = 0
        AND
            system_component != '1'
        AND
            source = 'programs'
    )
)
```

### LLM

- ℹ️ The name August is the user's example. It was not checked against a live list.
- ℹ️ No Ignore rating. Stored service rows stay for a later executable audit.
- ℹ️ The fleet Type column CSV names the property `listing`. Format `kind` rebinds the lookup to `source`.
- ℹ️ A service name matches `source` `programs` only. Appx and Chocolatey names do not hide a service.
- ℹ️ ASCII `lower` is the case fold. SQLite does not fold other letters.
- ℹ️ The spreadsheet uses `IN` on `(agent_id, lower(name))`. A name-only subquery cannot tell the outer machine from the inner `programs` row.
- ℹ️ `Programs.machines` is unchanged. It lists one chosen source.
- ✔️ `meson compile -C build` succeeded. The live list was not reloaded. The running server still answers with the old query until it is restarted from this build.
