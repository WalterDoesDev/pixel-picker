import Foundation
import Observation

@MainActor
@Observable
final class AskModel {
    enum Detection { case notStarted, searching, done }

    enum Status {
        case waiting
        case answered(String)
        case failed(String)
        case stopped
        case denied
    }

    struct Exchange: Identifiable {
        let id = UUID()
        let question: String
        let assistant: AssistantKind
        var status: Status
    }

    struct Request {
        let question: String
        let assistant: AssistantKind
    }

    private static let alwaysAllowKey = "alwaysAllowedAssistants"

    let store: PhoneStore

    private(set) var detection: Detection = .notStarted
    private(set) var available: [AssistantKind] = []
    var assistant: AssistantKind = .claude
    private(set) var exchanges: [Exchange] = []

    /// Assistants the person said "Always Allow" to. Saved between launches.
    private(set) var alwaysAllowed: Set<AssistantKind>

    /// Drives the permission box.
    var isAskingPermission = false
    private(set) var pendingRequest: Request?

    private var environment: [String: String] = [:]
    private var executables: [AssistantKind: URL] = [:]
    private var runningTask: Task<Void, Never>?

    init(store: PhoneStore) {
        self.store = store
        let saved = UserDefaults.standard.stringArray(forKey: Self.alwaysAllowKey) ?? []
        alwaysAllowed = Set(saved.compactMap(AssistantKind.init(rawValue:)))
    }

    var isRunning: Bool { runningTask != nil }

    // MARK: Finding assistants

    func detectIfNeeded() async {
        if detection == .notStarted { await detect() }
    }

    func detect() async {
        detection = .searching
        let found = await AssistantLocator.locate()
        environment = found.environment
        executables = found.executables
        available = AssistantKind.allCases.filter { found.executables[$0] != nil }
        if !available.contains(assistant), let first = available.first {
            assistant = first
        }
        detection = .done
    }

    // MARK: Asking, with permission

    func send(_ text: String) {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isRunning, available.contains(assistant) else { return }
        let request = Request(question: question, assistant: assistant)
        if alwaysAllowed.contains(request.assistant) {
            start(request)
        } else {
            pendingRequest = request
            isAskingPermission = true
        }
    }

    func allowPending(always: Bool) {
        guard let request = pendingRequest else { return }
        pendingRequest = nil
        if always { setAlwaysAllowed(request.assistant, true) }
        start(request)
    }

    func denyPending() {
        guard let request = pendingRequest else { return }
        pendingRequest = nil
        exchanges.append(Exchange(question: request.question, assistant: request.assistant, status: .denied))
    }

    func setAlwaysAllowed(_ kind: AssistantKind, _ allowed: Bool) {
        if allowed { alwaysAllowed.insert(kind) } else { alwaysAllowed.remove(kind) }
        UserDefaults.standard.set(alwaysAllowed.map(\.rawValue).sorted(), forKey: Self.alwaysAllowKey)
    }

    func stop() {
        runningTask?.cancel()
    }

    func clear() {
        guard !isRunning else { return }
        exchanges.removeAll()
    }

    private func start(_ request: Request) {
        guard let executable = executables[request.assistant] else { return }
        let prompt = makePrompt(for: request.question)
        let environment = environment
        let exchange = Exchange(question: request.question, assistant: request.assistant, status: .waiting)
        exchanges.append(exchange)

        runningTask = Task {
            let status: Status
            do {
                let answer = try await AssistantLocator.ask(
                    request.assistant, executable: executable, prompt: prompt, environment: environment
                )
                status = .answered(answer)
            } catch is CancellationError {
                status = .stopped
            } catch {
                status = .failed(error.localizedDescription)
            }
            if let index = exchanges.firstIndex(where: { $0.id == exchange.id }) {
                exchanges[index].status = status
            }
            runningTask = nil
        }
    }

    private func makePrompt(for question: String) -> String {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let phoneList = (try? encoder.encode(store.allPhones)).map { String(decoding: $0, as: UTF8.self) } ?? "[]"

        var prompt = """
        You are helping someone choose a Google Pixel phone in a Mac app called Pixel Picker. \
        Answer in plain, friendly language for a non-technical person, in a few short paragraphs at most. \
        Use the phone list below. "heat" and "speed" are rough scores from 1 to 5 based on published \
        reviews and benchmarks (5 is hottest or fastest), and "launchPrice" is the US launch price in dollars. \
        If you are not sure about something, say so.

        Phone list (JSON):
        \(phoneList)

        """

        if let selected = store.phone(withID: store.selection) {
            prompt += "\nThe person currently has the \(selected.name) selected in the app.\n"
        }

        let earlier = exchanges.suffix(4).compactMap { exchange -> String? in
            guard case .answered(let answer) = exchange.status else { return nil }
            return "Question: \(exchange.question)\nAnswer: \(answer)"
        }
        if !earlier.isEmpty {
            prompt += "\nEarlier in this conversation:\n\(earlier.joined(separator: "\n\n"))\n"
        }

        prompt += "\nQuestion: \(question)\n"
        return prompt
    }
}
