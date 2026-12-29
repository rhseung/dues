import Foundation
import Testing

@Suite struct CLITests {
    private func sample() throws -> (Sandbox, netflix: String) {
        let sandbox = try Sandbox()
        let netflix = try sandbox.add(
            "Netflix", "13500", "--start", "2026-01-09", "--category", "엔터테인먼트", "--list", "개인")
        try sandbox.add(
            "iCloud+", "2.99", "--currency", "usd", "--start", "2026-03-31", "--notes", "200GB")
        try sandbox.add("ChatGPT", "29000", "--start", "2026-12-05", "--trial-end", "2027-01-05")
        return (sandbox, netflix)
    }

    @Test func readCommandsMatchStoredOutput() throws {
        let (sandbox, netflix) = try sample()
        let changed = try sandbox.run("update", netflix, "--amount", "17000", "--json")
        try expectMatches(changed.stdout, "update.json")
        try expectMatches(try sandbox.run("list", "--json").stdout, "list.json")
        try expectMatches(try sandbox.run("show", netflix, "--json").stdout, "show.json")
        try expectMatches(try sandbox.run("upcoming", "--json").stdout, "upcoming.json")
        try expectMatches(
            try sandbox.run("summary", "--month", "2027-01", "--json").stdout, "summary.json")
        try expectMatches(try sandbox.run("summary").stdout, "summary.txt")
    }

    @Test func listFiltersByStatus() throws {
        let (sandbox, netflix) = try sample()
        #expect(try sandbox.run("status", netflix, "canceled").status == 0)
        let trial = try sandbox.run("list", "--status", "trial").stdout
        #expect(trial.contains("ChatGPT") && !trial.contains("iCloud+"))
        #expect(try sandbox.run("list", "--status", "canceled").stdout.contains("Netflix"))
    }

    @Test func exitCodesTellFailuresApart() throws {
        let (sandbox, netflix) = try sample()
        let missing = try sandbox.run("show", "ABCDEF", "--json")
        #expect(missing.status == 3)
        #expect(missing.stdout.isEmpty)
        try expectMatches(missing.stderr, "error-not-found.json")

        let twin = ["add", "--name", "Netflix", "--amount", "1", "--start", "2026-01-09"]
        let process = sandbox.process(twin)
        process.standardError = FileHandle.nullDevice
        try process.run()
        process.waitUntilExit()
        #expect(process.terminationStatus == 4)

        #expect(try sandbox.run("update", netflix, "--amount", "1,000").status == 64)
        #expect(try sandbox.run("update", netflix, "--amount", "1.5").status == 64)
        #expect(try sandbox.run("update", netflix).status == 64)
        #expect(try sandbox.run("list", "--nope").status == 64)
        let usage = try sandbox.run("add", "--json")
        #expect(usage.status == 64)
        #expect(usage.stderr.contains(#""code" : "invalid_input""#))
        #expect(try sandbox.run("--help").status == 0)
        #expect(try sandbox.run("--version").stdout == "0.2.1\n")
    }

    @Test func importSkipsWhatIsAlreadyThere() throws {
        let (sandbox, _) = try sample()
        let file = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).csv")
        try Data("이름,금액,시작일\nNetflix,17000,2026-01-09\nSpotify,11990,2026-02-02\n".utf8)
            .write(to: file)
        let path = file.path(percentEncoded: false)
        let preview = try sandbox.run("import", path, "--dry-run", "--json")
        try expectMatches(preview.stdout, "import.json")
        #expect(try !sandbox.run("list").stdout.contains("Spotify"))
        #expect(try sandbox.run("import", path).status == 0)
        #expect(try sandbox.run("list").stdout.contains("Spotify"))
        #expect(try sandbox.run("import", path).stdout.contains("추가\t") == false)
        #expect(try sandbox.run("import", "/nope.csv").status == 64)
    }

    @Test func deleteNeedsConfirmation() throws {
        let (sandbox, netflix) = try sample()
        #expect(try sandbox.run("delete", netflix).status == 64)
        #expect(try sandbox.run("delete", netflix, "--dry-run").status == 0)
        #expect(try sandbox.run("show", netflix).status == 0)
        #expect(try sandbox.run("delete", netflix, "--yes").status == 0)
        #expect(try sandbox.run("show", netflix).status == 3)
    }

    @Test func dryRunAndNoneClearValues() throws {
        let (sandbox, netflix) = try sample()
        let preview = try sandbox.run(
            "update", netflix, "--category", "none", "--dry-run", "--json")
        #expect(try preview.json()["saved"] as? Bool == false)
        #expect(try sandbox.run("show", netflix, "--json").stdout.contains("엔터테인먼트"))
        #expect(try sandbox.run("update", netflix, "--category", "none").status == 0)
        #expect(!(try sandbox.run("show", netflix, "--json").stdout.contains("엔터테인먼트")))
    }

    @Test func sharedPlansReportMyPart() throws {
        let sandbox = try Sandbox()
        let id = try sandbox.add(
            "YouTube", "20000", "--start", "2026-01-26", "--people", "4")
        let shown = try sandbox.run("show", id, "--json").json()
        let subscription = try #require(shown["subscription"] as? [String: Any])
        #expect(subscription["amount"] as? String == "20000")
        #expect(subscription["my_amount"] as? String == "5000")
        #expect(subscription["people"] as? Int == 4)
        let upcoming = try sandbox.run("upcoming", "--days", "7", "--json").json()
        #expect((upcoming["total"] as? [String: Any])?["amount"] as? String == "5000")
        #expect(try sandbox.run("update", id, "--people", "21").status == 64)
        #expect(try sandbox.run("update", id, "--people", "1").status == 0)
        #expect(!(try sandbox.run("show", id, "--json").stdout.contains("my_amount")))
    }

    @Test func processesWritingAtOnceLoseNothing() throws {
        let sandbox = try Sandbox()
        let processes = (0..<16).map { index in
            sandbox.process([
                "add", "--name", "서비스 \(index)", "--amount", "1000", "--start", "2026-01-01",
            ])
        }
        for process in processes {
            process.standardOutput = FileHandle.nullDevice
            try process.run()
        }
        for process in processes { process.waitUntilExit() }
        #expect(processes.map(\.terminationStatus) == Array(repeating: 0, count: 16))
        let lines = try sandbox.run("list").stdout.split(separator: "\n")
        #expect(lines.count == 16)
    }

    @Test func peopleReadTheirLanguageAndProgramsReadOne() throws {
        let (sandbox, netflix) = try sample()
        let summary = try sandbox.run("summary", language: "en").stdout
        #expect(summary.contains("2026-12 total\t17686 KRW") && summary.contains("Monthly\t"))
        let help = try sandbox.run("add", "--help", language: "en").stdout
        #expect(help.contains("Service name.") && help.contains("Add a subscription."))
        #expect(!help.contains("field."))
        #expect(
            try sandbox.run("show", "ABCDEF", language: "en").stderr
                == "Error: Subscription not found: ABCDEF\nCheck the id with dues list.\n")

        let failure = try sandbox.run("show", "ABCDEF", "--json", language: "en")
        try expectMatches(failure.stderr, "error-not-found.json")
        #expect(
            try sandbox.run("show", netflix, "--json", language: "en").stdout
                == sandbox.run("show", netflix, "--json").stdout)
    }
}
