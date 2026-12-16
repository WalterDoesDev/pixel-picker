import SwiftUI

/// The Ask window: type a question, and Claude Code or Gemini answers it.
struct AskView: View {
    @Environment(AskModel.self) private var ask
    @State private var draft = ""
    @FocusState private var inputFocused: Bool

    var body: some View {
        @Bindable var ask = ask

        Group {
            switch ask.detection {
            case .notStarted, .searching:
                ProgressView("Looking for Claude Code and Gemini…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            case .done where ask.available.isEmpty:
                ContentUnavailableView {
                    Label("No Assistant Found", systemImage: "sparkles")
                } description: {
                    Text("Install Claude Code or the Gemini CLI on this Mac, then look again.")
                } actions: {
                    Button("Look Again") { Task { await ask.detect() } }
                        .buttonStyle(.glass)
                }
            case .done:
                conversation
            }
        }
        .frame(minWidth: 460, minHeight: 420)
        .navigationTitle("Ask")
        .toolbar {
            if ask.available.count > 1 {
                ToolbarItem(placement: .principal) {
                    Picker("Assistant", selection: $ask.assistant) {
                        ForEach(ask.available) { kind in
                            Text(kind.displayName).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                    .disabled(ask.isRunning)
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button("Clear", systemImage: "trash") { ask.clear() }
                    .disabled(ask.exchanges.isEmpty || ask.isRunning)
                    .help("Clear the conversation")
            }
        }
        .alert(
            ask.pendingRequest?.assistant.permissionTitle ?? "",
            isPresented: $ask.isAskingPermission,
            presenting: ask.pendingRequest
        ) { _ in
            Button("Allow Once") { ask.allowPending(always: false) }
            Button("Always Allow") { ask.allowPending(always: true) }
            Button("Don’t Allow", role: .cancel) { ask.denyPending() }
        } message: { request in
            Text(request.assistant.permissionMessage)
        }
        .task { await ask.detectIfNeeded() }
    }

    private var conversation: some View {
        VStack(spacing: 0) {
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 22) {
                        ForEach(ask.exchanges) { exchange in
                            ExchangeView(exchange: exchange)
                                .id(exchange.id)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .overlay {
                    if ask.exchanges.isEmpty {
                        ContentUnavailableView(
                            "Ask About These Phones",
                            systemImage: "sparkles",
                            description: Text("For example: Which phone has the best battery for under $800?")
                        )
                    }
                }
                .onChange(of: ask.exchanges.count) { scrollToEnd(proxy) }
                .onChange(of: ask.isRunning) { scrollToEnd(proxy) }
            }

            inputBar
        }
    }

    private var inputBar: some View {
        GlassEffectContainer(spacing: 10) {
            HStack(alignment: .bottom, spacing: 10) {
                TextField("Ask \(ask.assistant.displayName) about these phones", text: $draft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...5)
                    .focused($inputFocused)
                    .onSubmit { send() }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .glassEffect(.regular, in: .rect(cornerRadius: 18))

                if ask.isRunning {
                    Button("Stop", systemImage: "stop.fill") { ask.stop() }
                        .buttonStyle(.glass)
                        .controlSize(.large)
                        .help("Stop waiting for the answer")
                } else {
                    Button("Send", systemImage: "arrow.up") { send() }
                        .buttonStyle(.glassProminent)
                        .controlSize(.large)
                        .disabled(draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
        .padding(14)
        .onAppear { inputFocused = true }
    }

    private func send() {
        guard !ask.isRunning else { return }
        let text = draft
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        draft = ""
        ask.send(text)
    }

    private func scrollToEnd(_ proxy: ScrollViewProxy) {
        guard let last = ask.exchanges.last else { return }
        withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
    }
}

struct ExchangeView: View {
    let exchange: AskModel.Exchange

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(exchange.question)
                .font(.headline)
                .textSelection(.enabled)

            switch exchange.status {
            case .waiting:
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Asking \(exchange.assistant.displayName)…")
                        .foregroundStyle(.secondary)
                }
            case .answered(let answer):
                Text(Self.formatted(answer))
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
                Text(exchange.assistant.displayName)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            case .failed(let message):
                Label(message, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.red)
                    .textSelection(.enabled)
            case .stopped:
                Text("Stopped.")
                    .foregroundStyle(.secondary)
            case .denied:
                Text("Not sent, because you didn’t allow it.")
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Shows **bold**, *italics* and links from the answer, keeping its line breaks.
    private static func formatted(_ text: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace
        )
        return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
    }
}
