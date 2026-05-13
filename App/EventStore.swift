import Foundation

@Observable
@MainActor
final class EventStore {
    enum Activity: Equatable {
        case idle
        case started
        case thinking
        case tool(verb: String, detail: String?)
        case waitingForInput
        case done
    }

    enum TodoStatus: String, Equatable {
        case pending
        case inProgress = "in_progress"
        case completed
    }

    struct TodoItem: Identifiable, Equatable {
        let content: String
        let activeForm: String
        let status: TodoStatus
        var id: String { content }
    }

    private(set) var activity: Activity = .idle
    private(set) var sessionId: String?
    private(set) var model: String?
    private(set) var contextTokens: Int?
    private(set) var tasks: [TodoItem] = []

    private var idleTask: Task<Void, Never>?
    private var transcriptPath: String?

    init() {
        Task { await loadInitialTranscript() }
    }

    // MARK: - Derived

    var actionText: String {
        switch activity {
        case .idle: "Idle"
        case .started: "Started"
        case .thinking: "Thinking…"
        case .tool(let verb, _): verb
        case .waitingForInput: "Waiting for input"
        case .done: "Done"
        }
    }

    var detailText: String? {
        if case .tool(_, let detail) = activity { return detail }
        return nil
    }

    var isActive: Bool {
        switch activity {
        case .idle, .done: false
        default: true
        }
    }

    var modelDisplay: String? {
        model.map(Self.prettyModel)
    }

    // MARK: - Ingest

    func ingest(_ payload: [String: Any]) {
        let event = (payload["hook_event_name"] as? String) ?? ""
        if let session = payload["session_id"] as? String { sessionId = session }
        if let path = payload["transcript_path"] as? String { transcriptPath = path }

        switch event {
        case "SessionStart":
            setActivity(.started)
            tasks = []
            scheduleIdle(after: 3)
        case "UserPromptSubmit":
            setActivity(.thinking)
        case "PreToolUse":
            let tool = (payload["tool_name"] as? String) ?? ""
            let input = payload["tool_input"] as? [String: Any] ?? [:]
            if tool == "TodoWrite" {
                ingestTodoWrite(input: input)
            } else {
                let (verb, detail) = Self.describeTool(tool: tool, input: input)
                setActivity(.tool(verb: verb, detail: detail))
            }
        case "SubagentStart":
            let agentType = (payload["agent_type"] as? String) ?? "Agent"
            setActivity(.tool(verb: "Delegating", detail: agentType))
        case "Notification":
            let kind = (payload["notification_type"] as? String) ?? ""
            if kind == "permission_prompt" || kind == "idle_prompt" || kind == "elicitation_dialog" {
                setActivity(.waitingForInput)
            }
        case "Stop", "SubagentStop":
            setActivity(.done)
            scheduleIdle(after: 4)
        case "SessionEnd":
            setActivity(.idle)
        default:
            break
        }

        Task { await refreshTranscript() }
    }

    // MARK: - State helpers

    private func setActivity(_ next: Activity) {
        idleTask?.cancel()
        activity = next
    }

    private func scheduleIdle(after seconds: Int) {
        idleTask?.cancel()
        idleTask = Task { [weak self] in
            do {
                try await Task.sleep(for: .seconds(seconds))
                await MainActor.run { self?.activity = .idle }
            } catch {
                // cancelled — newer activity took over
            }
        }
    }

    private func ingestTodoWrite(input: [String: Any]) {
        guard let raw = input["todos"] as? [[String: Any]] else { return }
        tasks = raw.compactMap { item in
            guard let content = item["content"] as? String,
                  let activeForm = item["activeForm"] as? String,
                  let statusStr = item["status"] as? String,
                  let status = TodoStatus(rawValue: statusStr) else { return nil }
            return TodoItem(content: content, activeForm: activeForm, status: status)
        }
    }

    // MARK: - Transcript

    private func refreshTranscript() async {
        guard let path = transcriptPath else { return }
        guard let result = TranscriptReader.readLatest(path: path) else { return }
        model = result.model
        contextTokens = result.tokens
    }

    /// On launch, find the most recently modified `.jsonl` under `~/.claude/projects`
    /// and seed `sessionId`, `model`, `contextTokens` from it. So a freshly launched
    /// app already shows the last conversation's stats instead of "—" until the next
    /// hook fires.
    private func loadInitialTranscript() async {
        let projectsDir = Paths.claudeDir.appending(path: "projects")

        let url = await Task.detached(priority: .background) {
            Self.findNewestTranscript(in: projectsDir)
        }.value

        guard let url else { return }
        transcriptPath = url.path
        sessionId = url.deletingPathExtension().lastPathComponent
        await refreshTranscript()
    }

    nonisolated private static func findNewestTranscript(in projectsDir: URL) -> URL? {
        let fm = FileManager.default
        guard let projects = try? fm.contentsOfDirectory(
            at: projectsDir,
            includingPropertiesForKeys: [.contentModificationDateKey],
            options: [.skipsHiddenFiles]
        ) else { return nil }

        var best: (URL, Date)?
        for project in projects {
            guard let jsonls = try? fm.contentsOfDirectory(
                at: project,
                includingPropertiesForKeys: [.contentModificationDateKey],
                options: [.skipsHiddenFiles]
            ) else { continue }
            for url in jsonls where url.pathExtension == "jsonl" {
                let date = (try? url.resourceValues(forKeys: [.contentModificationDateKey])
                    .contentModificationDate) ?? .distantPast
                if best.map({ date > $0.1 }) ?? true {
                    best = (url, date)
                }
            }
        }
        return best?.0
    }

    // MARK: - Tool description

    private static func describeTool(tool: String, input: [String: Any]) -> (String, String?) {
        switch tool {
        case "Read", "Glob", "Grep":
            return ("Reading", basename(input["file_path"] as? String) ?? (input["pattern"] as? String))
        case "Edit", "MultiEdit":
            return ("Editing", basename(input["file_path"] as? String))
        case "Write":
            return ("Writing", basename(input["file_path"] as? String))
        case "Bash":
            let description = (input["description"] as? String) ?? ""
            let cmd = (input["command"] as? String) ?? ""
            let detail = description.isEmpty ? compactCommand(cmd) : description
            return ("Running", detail)
        case "WebFetch":
            return ("Fetching", input["url"] as? String)
        case "WebSearch":
            return ("Searching", input["query"] as? String)
        case "Agent":
            return ("Delegating", input["subagent_type"] as? String)
        case "AskUserQuestion":
            return ("Asking", nil)
        default:
            if tool.hasPrefix("mcp__") {
                let parts = tool.split(separator: "_", omittingEmptySubsequences: true)
                return ("MCP", parts.dropFirst().last.map(String.init))
            }
            return (tool.isEmpty ? "Working" : tool, nil)
        }
    }

    private static func basename(_ path: String?) -> String? {
        guard let path, !path.isEmpty else { return nil }
        return (path as NSString).lastPathComponent
    }

    private static func compactCommand(_ command: String) -> String {
        let trimmed = command.trimmingCharacters(in: .whitespaces)
        let limit = 42
        if trimmed.count <= limit { return trimmed }
        return String(trimmed.prefix(limit - 1)) + "…"
    }

    static func prettyModel(_ id: String) -> String {
        let lc = id.lowercased().replacingOccurrences(of: "claude-", with: "")
        let parts = lc.split(separator: "-").map(String.init)
        guard let family = parts.first else { return id }
        let nums = parts.dropFirst().compactMap { Int($0) }
        let cap = family.prefix(1).uppercased() + family.dropFirst()
        if nums.count >= 2 { return "\(cap) \(nums[0]).\(nums[1])" }
        if let n = nums.first { return "\(cap) \(n)" }
        return cap
    }
}

// MARK: - Transcript

enum TranscriptReader {
    struct Result { let model: String; let tokens: Int }

    static func readLatest(path: String) -> Result? {
        guard let handle = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? handle.close() }

        let size = (try? handle.seekToEnd()) ?? 0
        let chunk: UInt64 = 256 * 1024
        let offset = size > chunk ? size - chunk : 0
        try? handle.seek(toOffset: offset)
        guard let data = try? handle.readToEnd(),
              let text = String(data: data, encoding: .utf8) else { return nil }

        for line in text.split(separator: "\n").reversed() {
            guard let lineData = line.data(using: .utf8),
                  let object = try? JSONSerialization.jsonObject(with: lineData) as? [String: Any],
                  let message = object["message"] as? [String: Any],
                  let model = message["model"] as? String,
                  let usage = message["usage"] as? [String: Any] else { continue }
            let input = usage["input_tokens"] as? Int ?? 0
            let cacheCreate = usage["cache_creation_input_tokens"] as? Int ?? 0
            let cacheRead = usage["cache_read_input_tokens"] as? Int ?? 0
            let output = usage["output_tokens"] as? Int ?? 0
            let total = input + cacheCreate + cacheRead + output
            if total == 0 { continue }
            return Result(model: model, tokens: total)
        }
        return nil
    }
}
