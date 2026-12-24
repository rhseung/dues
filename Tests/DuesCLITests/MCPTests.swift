import Foundation
import Testing

@Suite struct MCPTests {
    private func request(_ id: Int, _ method: String, _ params: String = "{}") -> String {
        #"{"jsonrpc":"2.0","id":\#(id),"method":"\#(method)","params":\#(params)}"#
    }

    private func call(_ id: Int, _ tool: String, _ arguments: String = "{}") -> String {
        request(id, "tools/call", #"{"name":"\#(tool)","arguments":\#(arguments)}"#)
    }

    /// 요청을 하나씩 보내고 응답을 기다린다. 한꺼번에 보내면 서버가 동시에 처리해 순서가 섞인다.
    private func converse(_ sandbox: Sandbox, _ requests: [String]) throws -> [[String: Any]] {
        let process = sandbox.process(["mcp"])
        let input = Pipe()
        let output = Pipe()
        process.standardInput = input
        process.standardOutput = output
        process.standardError = FileHandle.nullDevice
        try process.run()
        let hello = request(
            0, "initialize",
            #"{"protocolVersion":"2025-11-25","capabilities":{},"clientInfo":{"name":"t","version":"1"}}"#
        )
        var buffer = Data()
        func exchange(_ line: String) throws -> [String: Any] {
            input.fileHandleForWriting.write(Data((line + "\n").utf8))
            while true {
                while let end = buffer.firstIndex(of: 0x0A) {
                    let message = buffer[buffer.startIndex..<end]
                    buffer = Data(buffer[(end + 1)...])
                    let object = try #require(
                        try JSONSerialization.jsonObject(with: message) as? [String: Any])
                    if object["id"] != nil { return object }
                }
                let chunk = output.fileHandleForReading.availableData
                try #require(!chunk.isEmpty, "서버가 응답 전에 끝났습니다.")
                buffer.append(chunk)
            }
        }
        _ = try exchange(hello)
        input.fileHandleForWriting.write(
            Data((#"{"jsonrpc":"2.0","method":"notifications/initialized"}"# + "\n").utf8))
        let responses = try requests.map(exchange)
        try input.fileHandleForWriting.close()
        process.waitUntilExit()
        #expect(process.terminationStatus == 0)
        return responses
    }

    private func pretty(_ value: Any) throws -> String {
        let data = try JSONSerialization.data(
            withJSONObject: value, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes])
        return try #require(String(bytes: data, encoding: .utf8))
    }

    @Test func toolListMatchesStoredOutput() throws {
        let response = try converse(try Sandbox(), [request(1, "tools/list")])[0]
        let result = try #require(response["result"] as? [String: Any])
        let tools = try #require(result["tools"] as? [[String: Any]])
        #expect(tools.count == 7)
        let sorted = tools.sorted {
            ($0["name"] as? String ?? "") < ($1["name"] as? String ?? "")
        }
        try expectMatches(try pretty(sorted), "mcp-tools.json")
    }

    @Test func toolsShareResultsWithTheCLI() throws {
        let sandbox = try Sandbox()
        let responses = try converse(
            sandbox,
            [
                call(
                    1, "add_subscription",
                    #"{"name":"Netflix","amount":"17000","start":"2026-01-09","payment_method":"none"}"#
                ),
                call(2, "list_upcoming_charges", #"{"days":30}"#),
                call(3, "add_subscription", #"{"name":"Netflix","amount":17000}"#),
                call(4, "update_subscription", #"{"id":"0000","amonut":"1"}"#),
                call(5, "get_subscription", #"{"id":"0000"}"#),
            ])
        let results = try responses.map { try #require($0["result"] as? [String: Any]) }
        try expectMatches(try pretty(results), "mcp-results.json")
        let upcoming = try sandbox.run("upcoming", "--json").json() as NSDictionary
        #expect(results[1]["structuredContent"] as? NSDictionary == upcoming)
    }
}
