# itchPocket — Project History & Regression Audit

> Append-only dated project decision log. Keep the canonical current state in [PROJECT_STATUS.md](PROJECT_STATUS.md).

## 2026-12-09 — Initial AI collaboration synchronization audit

### Sources inspected
- Reference repository: [Liano1027/Noita-IOS-Port](https://github.com/Liano1027/Noita-IOS-Port)
  - `AGENTS.md`
  - `AI_AGENT_START_HERE.md`
  - `docs/DYNAMIC_GUEST_MEMORY.md`
- Target repository: [Liano1125/Itch](https://github.com/Liano1125/Itch)
  - Main tree and current main HEAD `78b26452ce650afcd8bdaabf8385e8d1dcc63890`
  - README, project.yml, iOS build workflow
  - AppDatabase, DatabaseModels, DatabaseSchema, PersistencePolicies, AppDataStore, AppCacheManager, PersonalLibraryStore, GameDetailRepository
  - Legacy V1 compatibility and persistence policy tests
  - PR metadata #115, #114 and recent Actions runs
- Visible shared project conversation summaries from 2026-11-09 through 2026-11-13.

### Reference mechanism adopted
- Mandatory start-of-task synchronization.
- One rolling canonical project status document.
- Dated cross-conversation history and regression guardrails.
- Exact branch/commit/PR/workflow evidence.
- Explicit evidence levels and end-of-task write-back.
- Project-specific safety rules rather than copying Noita's game-porting constraints.

### Confirmed target project state
- Main is at `78b26452ce650afcd8bdaabf8385e8d1dcc63890` and contains a V1 legacy-store compatibility baseline.
- Main's AppDatabase still initializes a plain Schema and normal ModelConfiguration at that SHA; V1 schema declarations/tests are not proof that production uses a versioned migration plan.
- The V4 migration work is distributed across a long stacked branch/PR chain.
- PR #115 was closed without merge because it represented 1,112 commits / 181 changed files relative to main. It is reference-only.
- PR #114 is open and Draft, stacked on #113; its current head CI runs 46589159797 and 46589169418 succeeded on 2026-12-01. This does not prove merge or production cutover.
- PR #113 and #112 are also open stacked work. Verify all current ancestry before integration.
- The most recent Actions runs observed in this audit were dated 2026-12-01; current CI freshness is unverified.

### Historical user context captured
- The user repeatedly directed the assistant to continue the unified database management system / migration work and authorized repository read/write/modify actions.
- The user requested cancellation of daily automatic checks. Do not recreate those schedules without a new explicit request.
- The user supplied Eternum as a concrete gallery extraction example: screenshots were present on the itch.io page, while itchPocket showed no screenshots fetched. Keep this as an unresolved product issue until parser and persistence behavior are reproduced and tested.

### Review findings (source-level, not a fresh build)
- Positive: canonical SwiftData container, explicit V1 compatibility fixture, partial-vs-complete detail snapshot semantics, rollback-safe GameDetailRepository tests, cache cleanup preserving durable details, complete-snapshot-only deletion policy, calendar link preservation.
- Risk: verify the real production migration bootstrap and startup gate; audit every V4 ownership and conversion stage; preserve ambiguous legacy data; prove restart-safe journal/lock and staging recovery; run parity/integrity/reopen tests before cutover.
- No Xcode build, simulator test, IPA installation, or production migration was performed as part of this documentation audit.

### Files introduced
- `AI_AGENT_START_HERE.md`
- `AGENTS.md`
- `docs/PROJECT_STATUS.md`
- `docs/PROJECT_HISTORY_AUDIT.md`

### Verification status
- Documentation content prepared from inspected GitHub metadata and source.
- Repository writes and resulting commit SHAs are recorded in the task completion report and should be added here after commit confirmation if this file is subsequently revised.
