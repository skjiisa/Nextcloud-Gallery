import Testing
@testable import Nextcloud_Gallery

@MainActor
struct AlbumListTests {
    private let list = AlbumList()
    private let trip = Album(name: "Trip", photoCount: 4, coverFileId: "41")
    private let pets = Album(name: "Pets", photoCount: 2, coverFileId: "20")
    private let empty = Album(name: "New", photoCount: 0, coverFileId: nil)
    private enum FetchError: Error { case unavailable }

    // Perform the intervening action inside the fetch. The outer request has
    // started, but its response can't arrive until the action has finished.
    @Test func lateSuccessCannotReplaceNewerServerOrder() async throws {
        try await list.refresh {
            try await list.refresh { [trip, empty, pets] }
            return [pets, trip]
        }
        #expect(list.albums == [trip, empty, pets])
    }

    @Test func lateFailureAfterSuccessIsIgnored() async throws {
        try await list.refresh {
            try await list.refresh { [trip] }
            throw FetchError.unavailable
        }
        #expect(list.albums == [trip])
    }

    @Test func newestFailureIsReportedAndOlderSuccessStaysStale() async throws {
        try await list.refresh { [pets] }
        try await list.refresh {
            await #expect(throws: FetchError.unavailable) {
                try await list.refresh { throw FetchError.unavailable }
            }
            #expect(list.albums == [pets])
            return [trip]
        }
        #expect(list.albums == [pets])
    }

    @Test func renamePreservesPositionCountAndCoverDespiteLateResponse() async throws {
        try await list.refresh { [pets, trip, empty] }
        try await list.refresh {
            list.apply(.renamed(from: trip.name, to: "Summer"))
            return [pets, trip, empty]
        }
        let renamed = Album(name: "Summer", photoCount: 4, coverFileId: "41")
        #expect(list.albums == [pets, renamed, empty])
    }

    @Test func renameToAlreadyListedDestinationKeepsOneTile() async throws {
        try await list.refresh { [pets, trip, empty] }
        list.apply(.renamed(from: trip.name, to: pets.name))
        #expect(list.albums == [pets, empty])
    }

    @Test func createReplacesAnAlreadyListedAlbumAndSurvivesLateResponse() async throws {
        let alreadyListed = Album(name: empty.name, photoCount: 1, coverFileId: "8")
        try await list.refresh { [alreadyListed, trip] }
        try await list.refresh {
            list.apply(.created(empty))
            return [trip]
        }
        #expect(list.albums == [trip, empty])
    }

    @Test func deleteCannotBeUndoneByLateResponse() async throws {
        try await list.refresh { [trip, pets] }
        try await list.refresh {
            list.apply(.deleted(album: trip.name))
            return [trip, pets]
        }
        #expect(list.albums == [pets])
    }

    @Test func contentsChangeWaitsForPostEditCountAndCover() async throws {
        try await list.refresh { [trip] }
        try await list.refresh {
            list.apply(.contentsChanged(album: trip.name))
            return [Album(name: trip.name, photoCount: 1, coverFileId: "12")]
        }
        #expect(list.albums == [trip])

        let updated = Album(name: trip.name, photoCount: 5, coverFileId: "42")
        try await list.refresh { [updated] }
        #expect(list.albums == [updated])
    }

    @Test func albumNameMustBeOneNonemptyPathComponent() {
        #expect(AlbumEditor.validatedName(nil) == nil)
        #expect(AlbumEditor.validatedName(" \n\t") == nil)
        #expect(AlbumEditor.validatedName("Trip/Day 1") == nil)
        #expect(AlbumEditor.validatedName("  Été & neige #2 \n") == "Été & neige #2")
    }
}
