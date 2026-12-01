import XCTest
import SwiftData
@testable import itchPocket

final class AccountScopedLibraryRepositoryTests: XCTestCase {
    @MainActor
    private func makeContainer() throws -> ModelContainer {
        let schema = Schema(versionedSchema: ItchPocketSchemaV4.self)
        let configuration = ModelConfiguration(
            "itchPocket-v4-library-\(UUID().uuidString)",
            schema: schema,
            isStoredInMemoryOnly: true
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    @MainActor
    func testRetainedRepositoryCannotRecreateLibraryEntryAfterAccountRemoval() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 101, username: "test"))
        context.insert(DBGame(id: "game", title: "Game"))
        try context.save()

        let repository = try AccountScopedLibraryRepository(context: context, accountID: "itch:101")
        let account = try XCTUnwrap(context.fetch(FetchDescriptor<DBAccount>()).first)
        context.delete(account)
        try context.save()

        let now = Date(timeIntervalSince1970: 1_700_000_000)
        XCTAssertThrowsError(try repository.upsertEntry(StoredAccountLibraryEntry(
            gameID: "game", status: "playing", isFavorite: false, notes: "",
            addedAt: now, updatedAt: now
        )))
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<ItchPocketSchemaV4.DBLibraryEntry>()), 0)
    }

    @MainActor
    func testCollectionsMembershipAndStatusHistoryAreIsolatedAcrossAccounts() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 101, username: "account-a"))
        context.insert(DBAccount(itchUserID: 202, username: "account-b"))
        context.insert(DBGame(id: "shared-game", title: "Shared Game"))
        try context.save()

        let accountA = try AccountScopedLibraryRepository(context: context, accountID: "itch:101")
        let accountB = try AccountScopedLibraryRepository(context: context, accountID: "itch:202")

        try accountA.upsertCollection(collectionKey: "favorites", title: "A Favorites")
        try accountB.upsertCollection(collectionKey: "favorites", title: "B Favorites")
        try accountA.addGameToCollection(
            collectionKey: "favorites", gameID: "shared-game", sortOrder: 1
        )
        try accountB.addGameToCollection(
            collectionKey: "favorites", gameID: "shared-game", sortOrder: 9
        )
        try accountA.recordStatusEvent(
            eventKey: "status-1", gameID: "shared-game",
            fromStatus: nil, toStatus: "playing"
        )
        try accountB.recordStatusEvent(
            eventKey: "status-1", gameID: "shared-game",
            fromStatus: nil, toStatus: "completed"
        )

        XCTAssertEqual(try accountA.loadCollections(), [
            StoredAccountLibraryCollection(collectionKey: "favorites", title: "A Favorites")
        ])
        XCTAssertEqual(try accountB.loadCollections(), [
            StoredAccountLibraryCollection(collectionKey: "favorites", title: "B Favorites")
        ])
        XCTAssertEqual(try accountA.loadCollectionItems(collectionKey: "favorites").map(\.sortOrder), [1])
        XCTAssertEqual(try accountB.loadCollectionItems(collectionKey: "favorites").map(\.sortOrder), [9])
        XCTAssertEqual(try accountA.loadStatusEvents().map(\.toStatus), ["playing"])
        XCTAssertEqual(try accountB.loadStatusEvents().map(\.toStatus), ["completed"])

        try accountA.removeCollection(collectionKey: "favorites")
        XCTAssertTrue(try accountA.loadCollections().isEmpty)
        XCTAssertTrue(try accountA.loadCollectionItems(collectionKey: "favorites").isEmpty)
        XCTAssertEqual(try accountB.loadCollections().count, 1)
        XCTAssertEqual(try accountB.loadCollectionItems(collectionKey: "favorites").count, 1)
        XCTAssertEqual(try accountB.loadStatusEvents().count, 1)
    }

    @MainActor
    func testCollectionAndStatusWritesRejectRemovedAccountRegistry() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 303, username: "removed"))
        context.insert(DBGame(id: "game", title: "Game"))
        try context.save()

        let repository = try AccountScopedLibraryRepository(context: context, accountID: "itch:303")
        let account = try XCTUnwrap(context.fetch(FetchDescriptor<DBAccount>()).first)
        context.delete(account)
        try context.save()

        XCTAssertThrowsError(try repository.upsertCollection(
            collectionKey: "favorites", title: "Favorites"
        ))
        XCTAssertThrowsError(try repository.recordStatusEvent(
            eventKey: "event", gameID: "game", fromStatus: nil, toStatus: "playing"
        ))
        XCTAssertThrowsError(try repository.removeCollection(collectionKey: "favorites"))
        XCTAssertThrowsError(try repository.removeGameFromCollection(
            collectionKey: "favorites", gameID: "game"
        ))
        XCTAssertEqual(try context.fetchCount(
            FetchDescriptor<ItchPocketSchemaV4.DBLibraryCollection>()
        ), 0)
        XCTAssertEqual(try context.fetchCount(
            FetchDescriptor<ItchPocketSchemaV4.DBLibraryStatusEvent>()
        ), 0)
    }

    @MainActor
    func testAddEntryWithInitialStatusPersistsEntryAndHistoryTogether() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 101, username: "account-a"))
        context.insert(DBGame(id: "shared-game", title: "Shared Game"))
        try context.save()
        let repository = try AccountScopedLibraryRepository(context: context, accountID: "itch:101")
        let now = Date(timeIntervalSince1970: 1_800_000_600)

        try repository.addEntryWithInitialStatus(
            StoredAccountLibraryEntry(
                gameID: "shared-game", status: "playing", isFavorite: false, notes: "first",
                addedAt: now, updatedAt: now
            ),
            eventKey: "initial-playing"
        )

        XCTAssertEqual(try repository.loadEntries().map(\.gameID), ["shared-game"])
        let event = try XCTUnwrap(repository.loadStatusEvents().first)
        XCTAssertEqual(event.eventKey, "initial-playing")
        XCTAssertNil(event.fromStatus)
        XCTAssertEqual(event.toStatus, "playing")
    }

    @MainActor
    func testAddEntryWithInitialStatusRollsBackEntryWhenEventWriteFails() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 101, username: "account-a"))
        context.insert(DBGame(id: "shared-game", title: "Shared Game"))
        try context.save()
        let repository = try AccountScopedLibraryRepository(context: context, accountID: "itch:101")
        try repository.recordStatusEvent(
            eventKey: "duplicate-key", gameID: "shared-game",
            fromStatus: nil, toStatus: "paused"
        )
        let now = Date(timeIntervalSince1970: 1_800_000_600)

        XCTAssertThrowsError(try repository.addEntryWithInitialStatus(
            StoredAccountLibraryEntry(
                gameID: "shared-game", status: "playing", isFavorite: false, notes: "",
                addedAt: now, updatedAt: now
            ),
            eventKey: "duplicate-key"
        ))

        XCTAssertTrue(try repository.loadEntries().isEmpty)
        XCTAssertEqual(try repository.loadStatusEvents().map(\.toStatus), ["paused"])
    }

    @MainActor
    func testUpsertCannotCreateMembershipOrChangeStatusWithoutHistory() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 404, username: "history-guard"))
        context.insert(DBGame(id: "history-game", title: "History Game"))
        try context.save()

        let repository = try AccountScopedLibraryRepository(context: context, accountID: "itch:404")
        let now = Date(timeIntervalSince1970: 1_800_000_700)

        XCTAssertThrowsError(try repository.upsertEntry(StoredAccountLibraryEntry(
            gameID: "history-game", status: "playing", isFavorite: false, notes: "",
            addedAt: now, updatedAt: now
        ))) { error in
            guard let repositoryError = error as? AccountScopedLibraryRepository.RepositoryError,
                  case .missingLibraryEntry("history-game") = repositoryError else {
                return XCTFail("Expected missingLibraryEntry, got \(error)")
            }
        }
        XCTAssertTrue(try repository.loadEntries().isEmpty)

        try repository.addEntryWithInitialStatus(
            StoredAccountLibraryEntry(
                gameID: "history-game", status: "playing", isFavorite: false, notes: "before",
                addedAt: now, updatedAt: now
            ),
            eventKey: "history-initial"
        )

        XCTAssertThrowsError(try repository.upsertEntry(StoredAccountLibraryEntry(
            gameID: "history-game", status: "completed", isFavorite: true, notes: "after",
            addedAt: now, updatedAt: now.addingTimeInterval(60)
        ))) { error in
            guard let repositoryError = error as? AccountScopedLibraryRepository.RepositoryError,
                  case .statusChangeRequiresHistory("history-game") = repositoryError else {
                return XCTFail("Expected statusChangeRequiresHistory, got \(error)")
            }
        }

        let unchanged = try XCTUnwrap(repository.loadEntries().first)
        XCTAssertEqual(unchanged.status, "playing")
        XCTAssertEqual(unchanged.notes, "before")
        XCTAssertEqual(try repository.loadStatusEvents().map(\.eventKey), ["history-initial"])

        try repository.upsertEntry(StoredAccountLibraryEntry(
            gameID: "history-game", status: "playing", isFavorite: true, notes: "edited",
            addedAt: now, updatedAt: now.addingTimeInterval(120)
        ))
        XCTAssertEqual(try repository.loadEntries().first?.notes, "edited")
        XCTAssertEqual(try repository.loadStatusEvents().map(\.eventKey), ["history-initial"])

        try repository.changeStatus(
            gameID: "history-game",
            toStatus: "completed",
            eventKey: "history-completed",
            at: now.addingTimeInterval(180)
        )
        XCTAssertEqual(try repository.loadEntries().first?.status, "completed")
        XCTAssertEqual(try repository.loadStatusEvents().map(\.eventKey), [
            "history-completed", "history-initial"
        ].sorted())
    }

    @MainActor
    func testRemovingLibraryEntryAlsoRemovesOnlyThatAccountsMembershipsAndHistory() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 101, username: "account-a"))
        context.insert(DBAccount(itchUserID: 202, username: "account-b"))
        context.insert(DBGame(id: "shared-game", title: "Shared Game"))
        try context.save()

        let accountA = try AccountScopedLibraryRepository(context: context, accountID: "itch:101")
        let accountB = try AccountScopedLibraryRepository(context: context, accountID: "itch:202")
        let now = Date(timeIntervalSince1970: 1_800_000_600)

        try accountA.addEntryWithInitialStatus(StoredAccountLibraryEntry(
            gameID: "shared-game", status: "playing", isFavorite: true, notes: "A note",
            addedAt: now, updatedAt: now
        ), eventKey: "a-initial")
        try accountB.addEntryWithInitialStatus(StoredAccountLibraryEntry(
            gameID: "shared-game", status: "completed", isFavorite: false, notes: "B note",
            addedAt: now, updatedAt: now
        ), eventKey: "b-initial")
        try accountA.upsertCollection(collectionKey: "favorites", title: "A Favorites")
        try accountB.upsertCollection(collectionKey: "favorites", title: "B Favorites")
        try accountA.addGameToCollection(collectionKey: "favorites", gameID: "shared-game")
        try accountB.addGameToCollection(collectionKey: "favorites", gameID: "shared-game")
        try accountA.recordStatusEvent(
            eventKey: "a-status", gameID: "shared-game", fromStatus: nil, toStatus: "playing"
        )
        try accountB.recordStatusEvent(
            eventKey: "b-status", gameID: "shared-game", fromStatus: nil, toStatus: "completed"
        )

        try accountA.removeEntry(gameID: "shared-game")

        XCTAssertTrue(try accountA.loadEntries().isEmpty)
        XCTAssertTrue(try accountA.loadCollectionItems(collectionKey: "favorites").isEmpty)
        XCTAssertTrue(try accountA.loadStatusEvents().isEmpty)

        let remainingEntry = try XCTUnwrap(accountB.loadEntries().first)
        XCTAssertEqual(remainingEntry.status, "completed")
        XCTAssertEqual(remainingEntry.notes, "B note")
        XCTAssertEqual(try accountB.loadCollectionItems(collectionKey: "favorites").count, 1)
        XCTAssertEqual(try accountB.loadStatusEvents().map(\.eventKey), ["b-initial", "b-status"].sorted())
        XCTAssertEqual(try context.fetchCount(FetchDescriptor<DBGame>()), 1)
    }


    @MainActor
    func testChangeStatusRollsBackStatusWhenHistoryEventWriteFails() throws {
        let container = try makeContainer()
        let context = container.mainContext
        context.insert(DBAccount(itchUserID: 505, username: "status-rollback"))
        context.insert(DBGame(id: "rollback-game", title: "Rollback Game"))
        try context.save()

        let repository = try AccountScopedLibraryRepository(context: context, accountID: "itch:505")
        let now = Date(timeIntervalSince1970: 1_800_000_800)
        try repository.addEntryWithInitialStatus(
            StoredAccountLibraryEntry(
                gameID: "rollback-game", status: "playing", isFavorite: false, notes: "keep",
                addedAt: now, updatedAt: now
            ),
            eventKey: "rollback-initial"
        )
        try repository.recordStatusEvent(
            eventKey: "duplicate-transition",
            gameID: "rollback-game",
            fromStatus: nil,
            toStatus: "paused"
        )

        XCTAssertThrowsError(try repository.changeStatus(
            gameID: "rollback-game",
            toStatus: "completed",
            eventKey: "duplicate-transition",
            at: now.addingTimeInterval(60)
        ))

        let unchanged = try XCTUnwrap(repository.loadEntries().first)
        XCTAssertEqual(unchanged.status, "playing")
        XCTAssertEqual(unchanged.notes, "keep")
        XCTAssertEqual(unchanged.updatedAt, now)
        XCTAssertEqual(
            try repository.loadStatusEvents().map(\.eventKey).sorted(),
            ["duplicate-transition", "rollback-initial"]
        )
    }

}
