import Foundation
import Testing

/// 필드를 한 곳에만 더하고 나머지를 빠뜨리는 일을 막는다.
@Suite struct FieldTests {
    @Test(arguments: ["add", "update"])
    func everyMCPFieldIsAlsoACommandLineOption(command: String) throws {
        let tools = URL(filePath: #filePath).deletingLastPathComponent()
            .appending(path: "Expected/mcp-tools.json")
        let list = try #require(
            try JSONSerialization.jsonObject(with: Data(contentsOf: tools)) as? [[String: Any]])
        let tool = try #require(list.first { $0["name"] as? String == "\(command)_subscription" })
        let schema = try #require(tool["inputSchema"] as? [String: Any])
        let properties = try #require(schema["properties"] as? [String: Any])
        let help = try Sandbox().run(command, "--help").stdout
        // id는 옵션이 아니라 인자다.
        for name in properties.keys where name != "id" {
            #expect(help.contains("--\(name.replacing("_", with: "-"))"), "\(name)")
        }
    }

    /// 옵션이 도움말에만 있고 값으로 이어지지 않는 일을 막는다.
    @Test func everyOptionReachesTheSubscription() throws {
        let sandbox = try Sandbox()
        let id = try sandbox.add("시험", "1000", "--start", "2026-01-09")
        let changed = try sandbox.run(
            "update", id, "--name", "바꿈", "--amount", "9.99", "--currency", "usd",
            "--start", "2026-02-01", "--every", "2week", "--trial-end", "2026-03-01",
            "--end", "2027-03-01", "--planned-cancel", "2027-02-01", "--list", "업무",
            "--category", "엔터테인먼트", "--reminder", "3",
            "--notes", "메모", "--cancel-url", "https://example.com/cancel", "--people", "2",
            "--json")
        #expect(changed.status == 0)
        let result = try #require(try changed.json()["subscription"] as? [String: Any])
        let expected = [
            "name": "바꿈", "amount": "9.99", "currency": "USD", "start_date": "2026-02-01",
            "cycle": "2week", "trial_end_date": "2026-03-01", "end_date": "2027-03-01",
            "planned_cancel_date": "2027-02-01",
            "list": "업무", "category": "엔터테인먼트", "reminder": "3", "notes": "메모",
            "cancel_url": "https://example.com/cancel",
        ]
        for (key, value) in expected { #expect(result[key] as? String == value, "\(key)") }
        #expect(result["people"] as? Int == 2)
        #expect(try sandbox.run("update", id, "--payment-method", "없는 카드").status == 64)
    }

    @Test func changingOnlyTheCurrencyKeepsTheAmount() throws {
        let sandbox = try Sandbox()
        let id = try sandbox.add("시험", "17", "--start", "2026-01-09")
        let changed = try sandbox.run("update", id, "--currency", "usd", "--json").json()
        let result = try #require(changed["subscription"] as? [String: Any])
        #expect(result["amount"] as? String == "17.00")
        #expect(result["currency"] as? String == "USD")
    }
}
