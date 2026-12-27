import ArgumentParser
import DuesCore
import MCP

struct MCPCommand: AsyncParsableCommand {
    static let configuration = CommandConfiguration(
        commandName: "mcp", abstract: "stdio로 MCP 서버를 실행합니다.",
        discussion: "AI 도구의 MCP 설정에 명령 dues와 인자 mcp를 등록해 씁니다.")

    func run() async throws {
        let service = try Service.open()
        let server = Server(
            info: Implementation(name: "dues", version: Dues.version, title: "Dues"),
            instructions: """
                사용자의 구독 결제를 조회하고 고친다. 금액은 문자열과 통화 코드로 주고받고 날짜는 \
                yyyy-MM-dd다. 영구 삭제는 없다. 더 쓰지 않는 구독은 상태를 canceled나 archived로 바꾼다.
                """)
        for tool in MCPTools.all.sorted(by: { $0.order < $1.order }) {
            await server.addTool(tool.definition) { arguments, _ in
                await tool.call(arguments, in: service)
            }
        }
        try await server.start(transport: StdioTransport())
        try await server.waitUntilFinished()
    }
}
