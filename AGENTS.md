# itchPocket — AI Agent & Repository Collaboration Rules

## 1. Mandatory project synchronization

Before any project answer, bug investigation, code edit, PR review, CI check, migration decision, or user clarification:

1. Read `AI_AGENT_START_HERE.md`.
2. Read `docs/PROJECT_STATUS.md` in full.
3. Read `docs/PROJECT_HISTORY_AUDIT.md` whenever the task touches previous decisions, migrations, data ownership, regressions, PR stacking, or CI.
4. Inspect live GitHub state: default branch HEAD, relevant branch HEADs, PR state/base/head/diff, and recent workflow runs.
5. Inspect current source and tests for the affected behavior.

Do not assume a previous ChatGPT conversation or this document reflects the latest repository state.

## 2. Evidence discipline

Label claims as one of:

- **Confirmed:** directly supported by current source, current GitHub metadata, or a reproducible test/run.
- **Historical:** true for a specific past commit, PR, run, or user-provided test result.
- **Inferred:** a reasoned conclusion not yet directly tested.
- **Unverified:** not yet checked or evidence is insufficient.

Keep verification levels separate:

1. Code/document inspection
2. Static analysis or targeted script check
3. Unit/regression tests
4. CI workflow success for an exact commit
5. Build artifact creation and inspection
6. Install/run on a simulator or physical device
7. Production data migration and post-migration verification

A lower level never proves a higher one.

## 3. Git and PR safety

- Identify exact `owner/repo`, branch, commit SHA and PR before writing.
- Respect stacked PR base branches. Do not merge or retarget a child PR independently of its parent chain.
- A closed PR with `merged_at = null` is **not merged**.
- A successful CI run applies only to its exact commit and workflow run.
- Never force-push, rewrite history, delete branches, close/merge PRs, or change repository settings unless the user explicitly requests that specific action.
- Prefer focused commits and small PRs. Do not consolidate a huge historical branch without reviewing merge-base and full diff.
- Do not modify application source on main merely to make documentation updates convenient if active feature work is based on a different branch. Keep documentation changes scoped and state the target branch.

## 4. Database and migration invariants

- Treat the on-device database as user data. No destructive migration, reset, or cleanup without a verified backup and recovery path.
- Verify the real production bootstrap path (container creation, schema selection, migration plan, file URL, startup call sites), not just schema declarations.
- A versioned schema declaration alone does not establish that the production container uses it.
- Preserve V1 as an immutable representation of the shipped unversioned legacy schema. Never retrofit fields/models into V1 after establishing compatibility.
- Migration must be staged, restart-safe, idempotent, auditable, and recoverable after process termination.
- Validate row counts, field-level payload equality, uniqueness, foreign keys/references, ownership, and read-only reopen before cutover.
- Do not infer account ownership for legacy rows when the source does not prove it. Quarantine ambiguous/unassigned data rather than silently assigning it.
- Shared game/catalog data is global; personal library/status/notes/history and account-specific state must be scoped to the owning account; device-only data must remain device-scoped.
- Partial network/page snapshots must not delete omitted data. Only verified complete snapshots may be authoritative for deletion.
- Multi-record mutations (e.g. library entry + initial status event) must be atomic.
- Cache cleanup must preserve durable user data.

## 5. App-specific boundaries

- SwiftUI views are presentation; they should not independently own durable persistence.
- Feature stores should be facades over repositories, not parallel sources of truth.
- Repositories own persistence semantics and should expose explicit partial/complete snapshot behavior where applicable.
- Keep credentials in Keychain-backed services; never put tokens in project state docs or logs.
- Treat itch.io page parsing as untrusted/incomplete input. Verify page structure and section resolution before overwriting saved details or gallery.
- Preserve OAuth/PKCE security and avoid logging credentials or authorization codes.

## 6. CI and automation

- Check the workflow file and the exact run before reporting CI.
- Record run URL, branch, SHA, conclusion and relevant jobs.
- Do not create or reactivate scheduled/daily automation without an explicit new user request. Previously cancelled daily checks stay cancelled.
- CI success on a stacked branch does not mean the PR is merged or production behavior is deployed.

## 7. End-of-task synchronization

For each material change or finding:

1. Update `docs/PROJECT_STATUS.md` with current evidence and next steps.
2. Append a dated entry to `docs/PROJECT_HISTORY_AUDIT.md` for significant decisions, migration milestones, incidents, or reversals.
3. Update tests when behavior changes.
4. State exact changed paths and commit SHA/URL.
5. Clearly list what was not tested.

## 8. Security and privacy

Never commit secrets, OAuth tokens, user data exports, production databases, private game files/assets, save files, signing identities, or private build artifacts. Do not paste sensitive values into ChatGPT or repository documentation.
