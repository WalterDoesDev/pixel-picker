import Foundation

/// An AI assistant already installed on this Mac. Pixel Picker runs its command-line
/// tool, so it uses that person's own login and never sees a password or API key.
enum AssistantKind: String, CaseIterable, Identifiable, Sendable {
    case claude, gemini

    var id: Self { self }

    var displayName: String {
        switch self {
        case .claude: "Claude Code"
        case .gemini: "Gemini 4 Argon"
        }
    }

    var commandName: String {
        switch self {
        case .claude: "claude"
        case .gemini: "gemini"
        }
    }

    var permissionTitle: String {
        "Allow Pixel Picker to use \(displayName)?"
    }

    var permissionMessage: String {
        switch self {
        case .claude:
            "Your question and the phone list will be sent to Anthropic using the Claude Code account on this Mac. It may count toward your Claude usage limits. Claude won’t be able to read or change any files."
        case .gemini:
            "Your question and the phone list will be sent to Google using the Gemini CLI on this Mac, with the Gemini 4 Argon model. Gemini 4 Argon is a paid model, so this may be billed to your Google account. It runs in an empty folder and isn’t allowed to change files."
        }
    }

    /// Command-line arguments, and text to send on standard input.
    func invocation(prompt: String) -> (arguments: [String], input: String?) {
        switch self {
        case .claude:
            // No tools at all: Claude answers from the prompt only.
            // The prompt goes on standard input so it can't be mistaken for an option.
            return (["-p", "--output-format", "text", "--no-session-persistence",
                     "--strict-mcp-config", "--tools", ""], prompt)
        case .gemini:
            return (["-m", "gemini-4-argon", "-p", prompt], nil)
        }
    }
}

struct AssistantError: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

/// Finds the assistants' command-line tools and the environment they need.
enum AssistantLocator {
    struct Found: Sendable {
        var environment: [String: String]
        var executables: [AssistantKind: URL]
    }

    static func locate() async -> Found {
        var environment = await shellEnvironment() ?? ProcessInfo.processInfo.environment
        let home = FileManager.default.homeDirectoryForCurrentUser.path(percentEncoded: false)

        // Apps opened from the Dock don't get the Terminal's PATH, so add the usual install spots.
        var folders = (environment["PATH"] ?? "").split(separator: ":").map(String.init)
        folders += [
            "\(home)/.local/bin", "\(home)/.claude/local", "/opt/homebrew/bin", "/usr/local/bin",
            "\(home)/.npm-global/bin", "\(home)/.bun/bin", "\(home)/.volta/bin",
            "/usr/bin", "/bin",
        ]
        folders += nodeVersionFolders(home: home)
        var seen = Set<String>()
        folders = folders.filter { !$0.isEmpty && seen.insert($0).inserted }

        environment["PATH"] = folders.joined(separator: ":")
        environment["NO_COLOR"] = "1"
        environment["TERM"] = "dumb"

        var executables: [AssistantKind: URL] = [:]
        for kind in AssistantKind.allCases {
            for folder in folders {
                let path = "\(folder)/\(kind.commandName)"
                if FileManager.default.isExecutableFile(atPath: path) {
                    executables[kind] = URL(filePath: path)
                    break
                }
            }
        }
        return Found(environment: environment, executables: executables)
    }

    /// Reads the environment the person's own shell sets up (PATH, API keys and so on),
    /// the same way code editors do. Gives up after 10 seconds.
    private static func shellEnvironment() async -> [String: String]? {
        let shell = ProcessInfo.processInfo.environment["SHELL"] ?? "/bin/zsh"
        let marker = "__PIXEL_PICKER_ENV__"
        guard
            let result = try? await ProcessRunner.run(
                URL(filePath: shell),
                arguments: ["-i", "-l", "-c", "printf '\(marker)'; /usr/bin/env -0"],
                timeout: .seconds(10)
            ),
            !result.timedOut,
            let markerRange = result.output.range(of: marker, options: .backwards)
        else { return nil }

        var environment: [String: String] = [:]
        for entry in result.output[markerRange.upperBound...].split(separator: "\0") {
            guard let equals = entry.firstIndex(of: "=") else { continue }
            environment[String(entry[..<equals])] = String(entry[entry.index(after: equals)...])
        }
        return environment.isEmpty ? nil : environment
    }

    /// bin folders of Node versions installed with nvm, newest name first.
    private static func nodeVersionFolders(home: String) -> [String] {
        let root = "\(home)/.nvm/versions/node"
        let versions = (try? FileManager.default.contentsOfDirectory(atPath: root)) ?? []
        return versions.sorted(by: >).map { "\(root)/\($0)/bin" }
    }

    /// Asks one question and returns the answer text.
    static func ask(
        _ kind: AssistantKind,
        executable: URL,
        prompt: String,
        environment: [String: String]
    ) async throws -> String {
        let call = kind.invocation(prompt: prompt)
        let result = try await ProcessRunner.run(
            executable,
            arguments: call.arguments,
            environment: environment,
            input: call.input,
            timeout: .seconds(180)
        )
        if result.timedOut {
            throw AssistantError(message: "\(kind.displayName) didn’t answer within 3 minutes.")
        }
        let answer = result.output.trimmingCharacters(in: .whitespacesAndNewlines)
        if result.status != 0 || answer.isEmpty {
            let details = result.errorOutput.trimmingCharacters(in: .whitespacesAndNewlines)
            let shown = details.isEmpty ? answer : String(details.suffix(500))
            throw AssistantError(message: shown.isEmpty
                ? "\(kind.displayName) didn’t return an answer."
                : "\(kind.displayName) reported a problem: \(shown)")
        }
        return answer
    }
}
