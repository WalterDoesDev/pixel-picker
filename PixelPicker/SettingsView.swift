import SwiftUI

/// Pixel Picker ▸ Settings: lets the person take back an "Always Allow".
struct SettingsView: View {
    @Environment(AskModel.self) private var ask

    var body: some View {
        Form {
            Section {
                ForEach(AssistantKind.allCases) { kind in
                    LabeledContent(kind.displayName) {
                        if ask.alwaysAllowed.contains(kind) {
                            Button("Ask Every Time") { ask.setAlwaysAllowed(kind, false) }
                        } else {
                            Text("Asks every time")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            } header: {
                Text("Permission to Send Questions")
            } footer: {
                Text("Pixel Picker asks before sending a question unless you chose Always Allow.")
                    .foregroundStyle(.secondary)
            }
        }
        .formStyle(.grouped)
        .frame(width: 440)
        .fixedSize(horizontal: false, vertical: true)
    }
}
