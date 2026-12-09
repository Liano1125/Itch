# itchPocket — Canonical Project Status

> Last audited: 2026-12-09 (Asia/Tokyo)
> This is the single rolling status page. It is a navigation baseline; live GitHub state and source always take precedence.

## 1. Repository identity and live baseline

- Repository: [Liano1125/Itch](https://github.com/Liano1125/Itch)
- Default branch: `main`
- Main HEAD observed during this audit: `78b26452ce650afcd8bdaabf8385e8d1dcc63890` (2026-11-08, “Test compatibility of the legacy store with Schema V1”).
- Main tree observed: `78b26452ce650afcd8bdaabf8385e8d1dcc63890`.
- Important warning: main is not the complete representation of the later V4 migration work. Much of that work exists in a long stacked PR/branch chain. Always inspect the exact branch and PR before discussing implementation status.
- Reference collaboration pattern: [Noita-IOS-Port](https://github.com/Liano1027/Noita-IOS-Port), adapted for SwiftData/SQLite, account ownership, safe migration and itch.io parsing.

## 2. Project purpose and app architecture (confirmed from main source)

itchPocket is a SwiftUI iOS client for itch.io (iOS 18+; XcodeGen project). It supports discovery, personal library, game details, OAuth/account profile, game updates/calendar, Spark metadata, translation and image caching.

Key source areas:
- `Sources/App`: app entry and navigation.
- `Sources/Views`: SwiftUI presentation.
- `Sources/Models`: feature-facing state/store facades.
- `Sources/Services`: API/auth, persistence, cache, repositories and sync.
- `Tests`: persistence compatibility and regression policies.
- `.github/workflows/ios-build.yml`: simulator persistence tests, unsigned physical-device build, IPA packaging and nightly Release publishing.

Current main persistence foundation:
- `AppDatabase` owns a single SwiftData `ModelContainer` and a main context.
- Canonical record types include developer, game, library entry, game update, calendar event, Spark metadata, translation, discovery snapshot, update watch, library collection, library status event and app state.
- `GameDetailRepository` centralizes legacy game-detail persistence still stored on `DBGame`.
- `PersistencePolicies` explicitly distinguishes partial and complete snapshots and protects omitted history/source links.
- `AppCacheManager` intentionally excludes durable user records from rebuildable cache clearing.
- `DatabaseSchema.swift` defines a V1 versioned schema baseline. **On the audited main commit, `AppDatabase.init` still constructs a plain `Schema([...])` and a normal `ModelConfiguration`; therefore the presence of V1 declarations/tests must not be described as production migration bootstrap being active.** Re-check current branches for later V4 implementation.

## 3. Current database migration work — branch/PR evidence

The V4 effort is extensive and is not equivalent to a completed production migration.

Observed current PR chain at audit time:
- [PR #115](https://github.com/Liano1125/Itch/pull/115) — integration attempt closed **without merge**. Its own body says it contained 1,112 commits / 181 changed files relative to main and was retained as reference only. Do not treat its code as merged.
- [PR #114](https://github.com/Liano1125/Itch/pull/114) — atomic library status/history invariants; open, Draft, stacked on #113. Head `ce3273b979e377f9f6eb7772e389a24b6c716303`.
- [PR #113](https://github.com/Liano1125/Itch/pull/113) — catalog projection synchronization with library mutations; open, stacked on #112. Head `1c2f6b9f1bdd0251793f2da7009a653ca8af714a`.
- [PR #112](https://github.com/Liano1125/Itch/pull/112) — account library joins shared game catalog; open, stacked on #111. Head `cf15fd8044c5c2e26660a86d4e617280b32fc79d`.
- [PR #111](https://github.com/Liano1125/Itch/pull/111) — account-scoped personal library runtime bridge; open, stacked on #110.
- [PR #110](https://github.com/Liano1125/Itch/pull/110) — authenticated session to V4 account registry lifecycle; open.
- [PR #109](https://github.com/Liano1125/Itch/pull/109) — atomic add-to-library flow; open.
- Earlier PRs #80–#108 cover migration manifest, field-by-field verification, staging, lock/recovery, data ownership and account-scoped feature foundations. Their current state and ancestry must be checked live; do not infer merge status from branch existence.

### Critical PR stacking rule

#114 is stacked on #113, which is stacked on #112, and so on. A child passing CI does not make it independently mergeable. Preserve the dependency chain and verify the current base/head graph before integration.

## 4. CI evidence and freshness

At audit time the most recent repository Actions runs returned by the API were from 2026-12-01:
- [Run 46589159797](https://github.com/Liano1125/Itch/actions/runs/46589159797): push CI, PR #114 head `ce3273b...`, success.
- [Run 46589169418](https://github.com/Liano1125/Itch/actions/runs/46589169418): pull-request CI, same head, success.
- The PR description reports persistence regression tests, migration-lock recovery checks, physical-device build, app inspection, unsigned IPA packaging and artifact upload.
- Earlier latest successful runs include #113 head `1c2f6b9...` (runs 46562410317 and 46562405986).
- A failure was observed for integration branch head `4b971399...` (run 46264623907); this was the oversized consolidation PR later closed without merge.
- CI evidence is historical to the exact SHA/run. No post-2026-12-01 run was observed in this audit. Re-query Actions before relying on these results.

## 5. Project conversation context available to this audit

The visible shared-project conversation summaries show repeated work from 2026-11-09 through 2026-11-13 on:
- continuing the unified database management / V4 migration effort;
- repeatedly checking test and CI results and proceeding with the user's authorization;
- reviewing repository updates and code to assess migration progress;
- investigating the game gallery failure using Eternum as a concrete example, where itch.io page screenshots existed but itchPocket reported that no screenshots had been fetched;
- the user explicitly authorizing broad repository read/write/modify work and asking to cancel daily automatic checks.

This is a summary of the project conversations exposed to this task, not a claim that every historical message or attachment was independently available. For future tasks, use actual conversation context where available and keep new decisions in this repository.

## 6. Confirmed source-level findings and review notes

### Positive foundations
- One canonical SwiftData container is defined in `AppDatabase`.
- V1 legacy-schema compatibility is explicitly tested by reopening an unversioned legacy store with V1 schema and checking representative records and field values.
- Detail persistence distinguishes partial and complete page snapshots, preserving cached values when a page section is unresolved.
- Repository save failure tests verify that detail mutations are restored without discarding unrelated pending context changes.
- Cache cleanup explicitly preserves durable game details and removes only rebuildable cache records plus avatar cache state.
- Library update deletion policy requires a positively identified complete snapshot.
- Calendar source-update links are preserved unless explicitly cleared.

### Risks / unfinished proof
- Production migration activation must be verified from the actual startup/container construction path. Main's `AppDatabase` is still plain-schema based at the audited SHA.
- V4 work is spread across many stacked branches and has not been proven merged to main by the observed PR state.
- Verify the actual latest state of V4 migration bootstrap, manifest, staging, reference integrity, account ownership and recovery before calling any phase complete.
- Verify the production startup gate does not accidentally open/write the legacy V3 store before migration preflight/recovery has completed.
- Confirm every legacy model/field has an explicit disposition: migrate, retain, quarantine, or intentionally discard. Do not infer ownership for ambiguous legacy personal records.
- Confirm migration journal and cross-process lock semantics under crash/restart, including stale owner recovery and idempotent retries.
- Confirm backup integrity, staging reopen, SQLite integrity, foreign-key/reference checks, field-by-field payload parity and rollback before cutover.
- The screenshot/gallery extraction issue remains a separate product correctness item: inspect the actual Eternum page DOM/network response and parser selectors, persist resolved gallery URLs, and prove they survive cache cleanup/relaunch. Do not mark solved from the existence of screenshot URLs on the web page alone.
- Audit OAuth/session state, account switching, Spark metadata ownership, update-watch ownership, calendar ownership and catalog projection synchronization as separate data scopes.

## 7. Operational rules

- Do not run destructive migration or reset production data without a verified backup and recovery procedure.
- Do not merge stacked PRs independently.
- Do not re-enable daily automation that the user asked to cancel.
- Keep secrets, OAuth tokens, production DB files, user save data and private game assets out of Git.
- Treat partial network/page data as non-authoritative for deletion.
- Distinguish source-level checks, unit tests, CI, IPA build, simulator/device execution and production migration verification.

## 8. Next actions

1. Re-query live main, branch heads, all relevant PR states/diffs and Actions since this audit; the repository may have advanced.
2. Identify the canonical V4 integration branch and verify its merge base with main. Do not reuse PR #115's 1,112-commit / 181-file consolidation approach.
3. Review the full migration pipeline end-to-end: V1 baseline → legacy inventory → ownership classification → backup → staging conversion → payload/reference/integrity verification → read-only reopen → startup gate → atomic cutover → rollback/recovery.
4. Confirm CI on the exact integration candidate and run migration-specific tests; record run IDs and SHA.
5. Reproduce and fix the Eternum screenshot/gallery extraction issue with parser-level fixtures and persistence/relaunch tests.
6. Update this page after every material finding or merge. Append important decisions to the history audit.

## 9. Audit metadata

- Audit date: 2026-12-09
- Main SHA: `78b26452ce650afcd8bdaabf8385e8d1dcc63890`
- Latest observed V4 child PR SHA: `ce3273b979e377f9f6eb7772e389a24b6c716303` (#114)
- Verification: GitHub repository tree, selected source/test/workflow files, PR metadata and recent Actions run metadata inspected. No local Xcode build or physical-device test was run by this audit.
