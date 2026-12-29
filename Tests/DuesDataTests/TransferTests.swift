import DuesCore
import DuesData
import Foundation
import Testing

@Suite struct TransferTests {
    private let today: CalendarDay

    init() throws { today = try day("2026-12-25") }

    private func read(_ text: String, _ library: Library = Library()) throws -> ImportResult {
        try SheetImport.read(Data(text.utf8), into: library, today: today)
    }

    @Test func readsEnglishSheet() throws {
        let result = try read(
            """
            Name,Price,Billing Cycle,Next Payment,Category,Notes
            Netflix,"₩17,000",Monthly,"January 9, 2027",OTT,"가족, 공유
            계정"
            Notion,US$120.00,Yearly,2027/03/01,,
            """)
        #expect(result.skipped.isEmpty)
        let netflix = try #require(result.candidates.first)
        #expect(netflix.draft.price == Money(minorUnits: 17_000, currency: .krw))
        #expect(try netflix.draft.startDay == day("2027-01-09"))
        #expect(netflix.categoryName == "OTT")
        #expect(netflix.draft.notes == "가족, 공유\n계정")
        let notion = try #require(result.candidates.last)
        #expect(notion.draft.price == Money(minorUnits: 12_000, currency: .usd))
        #expect(notion.draft.cycle == .yearly)
        #expect(notion.categoryName == "생산성")
    }

    @Test func reportsRowsItCannotRead() throws {
        let result = try read(
            """
            서비스,월 요금,결제일,주기
            Spotify,11990원,2026-12-02,매월
            모름,무료,2026-12-02,매월
            이상함,1000,어제,매월
            주기,1000,2026-12-02,가끔
            날짜 없음,5000,,
            """)
        #expect(result.candidates.map(\.draft.name) == ["Spotify", "날짜 없음"])
        #expect(result.candidates.map(\.assumesToday) == [false, true])
        #expect(result.skipped.map(\.line) == [3, 4, 5])
    }

    @Test func rejectsSheetsWithoutRequiredColumns() {
        #expect(throws: ImportError.missingColumn(.amount)) { try read("이름,메모\nA,B") }
        #expect(throws: ImportError.nothingFound) { try read("\n\n") }
    }

    @Test func readsKoreanExcelEncoding() throws {
        let korean = String.Encoding(
            rawValue: CFStringConvertEncodingToNSStringEncoding(
                CFStringEncoding(CFStringEncodings.dosKorean.rawValue)))
        let data = try #require("이름;금액\r\n티빙;9500\r\n".data(using: korean))
        let result = try SheetImport.read(data, into: Library(), today: today)
        #expect(result.candidates.map(\.draft.name) == ["티빙"])
    }

    @Test(arguments: [
        ("1,000", "KRW", "1000"), ("9,99", "EUR", "9.99"), ("1,299.50", "USD", "1299.50"),
        ("1,299", "USD", "1299.00"),
    ])
    func readsAmounts(_ text: String, _ currency: String, _ expected: String) throws {
        let result = try read("이름,금액,통화\nA,\"\(text)\",\(currency)")
        #expect(result.candidates.first?.draft.price.plainText == expected)
    }

    @Test func csvExportComesBackUnchanged() throws {
        let store = try makeStore()
        try store.add(try sampleCandidates())
        let library = try store.library()
        let result = try SheetImport.read(
            SheetExport.csv(library, today: today), into: library, today: today)
        #expect(result.skipped.isEmpty)
        #expect(!result.candidates.contains { !$0.isExisting })

        let other = try makeStore()
        try other.add(result.candidates)
        #expect(
            SheetExport.csv(try other.library(), today: today)
                == SheetExport.csv(library, today: today))
    }

    @Test func addingCandidatesReusesAndCreatesGroups() throws {
        let store = try makeStore()
        try store.add(try sampleCandidates())
        let library = try store.library()
        #expect(library.subscriptions.map(\.name) == ["Netflix", "잡지"])
        #expect(library.categories.count == Defaults.categories.count + 1)
        #expect(library.category(library.subscriptions[0].categoryID)?.name == "엔터테인먼트")
        #expect(library.category(library.subscriptions[1].categoryID)?.name == "읽을거리")
        #expect(library.paymentMethods.map(\.name) == ["카드"])
        #expect(try library.subscriptions[1].status == .canceled(on: day("2026-11-01")))
    }

    @Test func backupRestoresEverything() throws {
        let store = try makeStore()
        let ids = try store.add(try sampleCandidates()).map(\.id)
        var photo = SubscriptionDraft(try store.library().subscriptions[1], on: today)
        photo.icon.image = Data([1, 2, 3])
        try store.update(ids[1], with: photo, today: today)
        try store.setPrice(
            ids[0], Money(minorUnits: 19_000, currency: .krw), from: try day("2027-02-01"))
        var preferences = Preferences()
        preferences.baseCurrency = .usd
        preferences.favoriteCurrencies = [.jpy]
        try store.save(preferences)
        try store.save(
            PaymentMethod(
                id: UUID(), name: "생활비", last4: "1234", colorHex: PaymentMethod.colors[5],
                pattern: .moon, order: 2))
        let library = try store.library()
        let data = try Backup.data(library, now: Date(timeIntervalSince1970: 0))
        #expect(try Backup.library(from: data) == library)

        let other = try makeStore()
        try other.restore(try Backup.library(from: data))
        #expect(try other.library() == library)
        try other.restore(try Backup.library(from: data))
        #expect(try other.library() == library)
    }

    @Test func backupsWithoutCardColorsStillOpen() throws {
        var library = Library()
        library.paymentMethods = [
            PaymentMethod(id: UUID(), name: "카드", last4: nil, colorHex: "000000", order: 1)
        ]
        let data = try Backup.data(library, now: Date(timeIntervalSince1970: 0))
        let old = try #require(String(bytes: data, encoding: .utf8))
            .replacing(#""color" : "000000","#, with: "")
            .replacing(#""pattern" : "waves""#, with: #""unknown" : 0"#)
        let method = try #require(
            try Backup.library(from: Data(old.utf8)).paymentMethods.first)
        #expect(method.colorHex == PaymentMethod.colors[0])
        #expect(method.pattern == .waves)
    }

    @Test func backupRefusesFilesItCannotTrust() {
        #expect(throws: ImportError.unreadable) { try Backup.library(from: Data("{}".utf8)) }
        #expect(throws: ImportError.newerBackup) {
            try Backup.library(from: Data(#"{"version": 99}"#.utf8))
        }
    }

    @Test func emptyLibraryDoesNotOverwriteBackup() throws {
        let store = try makeStore()
        try store.add(try sampleCandidates())
        let folder = temporaryDirectory()
        #expect(try Backup.write(try store.library(), to: folder, device: "내 Mac/1"))
        let file = folder.appending(path: "Dues-내-Mac-1.json")
        let saved = try Data(contentsOf: file)
        #expect(try !Backup.write(Library(), to: folder, device: "내 Mac/1"))
        #expect(try Data(contentsOf: file) == saved)
    }

    @Test func readsAppStoreScreen() throws {
        let result = try ReceiptImport.read(
            lines: [
                "9:41", "구독", "활성", "YouTube Premium", "Premium (1개월)", "2027년 1월 3일에 갱신",
                "W14,900", "Bear", "Bear Pro (1년)", "3월 2일에 갱신", "iCloud+", "₩4,400",
                "200GB", "12월 31일에 갱신", "비활성", "Old App", "2025년 1월 1일에 만료됨",
            ], into: Library(), today: today)
        #expect(result.candidates.map(\.draft.name) == ["YouTube Premium", "Bear", "iCloud+"])
        #expect(result.candidates.map(\.needsPrice) == [false, true, false])
        #expect(result.candidates.map(\.draft.cycle) == [.monthly, .yearly, .monthly])
        #expect(
            result.candidates.map(\.draft.startDay.iso) == [
                "2027-01-03", "2027-03-02", "2026-12-31",
            ])
        #expect(result.candidates[0].draft.price.minorUnits == 14_900)
    }

    private func sampleCandidates() throws -> [ImportCandidate] {
        var netflix = ImportCandidate(
            draft: SubscriptionDraft(
                name: "Netflix", price: Money(minorUnits: 17_000, currency: .krw),
                cycle: .monthly, startDay: try day("2026-01-09")))
        netflix.categoryName = "엔터테인먼트"
        netflix.draft.reminder = .daysBefore(3)
        netflix.draft.people = 4
        netflix.draft.plannedCancelDay = try day("2027-01-08")
        netflix.draft.notes = "쉼표, \"따옴표\"\n줄바꿈"
        var magazine = ImportCandidate(
            draft: SubscriptionDraft(
                name: "잡지", price: Money(minorUnits: 1_250, currency: .usd),
                cycle: .every(2, .week), startDay: try day("2026-02-01")))
        magazine.categoryName = "읽을거리"
        magazine.paymentMethodName = "카드"
        magazine.status = .canceled(on: try day("2026-11-01"))
        return [netflix, magazine]
    }
}
