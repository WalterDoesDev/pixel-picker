import AppKit
import SwiftUI

@main
struct PixelPickerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var store: PhoneStore
    @State private var ask: AskModel

    init() {
        let store = PhoneStore()
        _store = State(initialValue: store)
        _ask = State(initialValue: AskModel(store: store))
    }

    var body: some Scene {
        Window("Pixel Picker", id: "main") {
            ContentView()
                .environment(store)
        }
        .defaultSize(width: 1000, height: 650)
        .commands {
            CommandGroup(replacing: .newItem) { }
            SidebarCommands()
            InspectorCommands()
            PhoneCommands(store: store)
        }

        Window("Ask", id: "ask") {
            AskView()
                .environment(ask)
        }
        .defaultSize(width: 540, height: 620)

        Settings {
            SettingsView()
                .environment(ask)
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}

/// The Sort, Filter and Ask commands in the menu bar.
struct PhoneCommands: Commands {
    let store: PhoneStore
    @Environment(\.openWindow) private var openWindow

    var body: some Commands {
        CommandMenu("Sort") {
            ForEach(PhoneSort.allCases) { option in
                Toggle(option.title, isOn: Binding(
                    get: { store.sort == option },
                    set: { if $0 { store.sort = option } }
                ))
                .keyboardShortcut(option.shortcut, modifiers: .command)
            }
        }
        CommandMenu("Filter") {
            Button("Reset Filters") { store.resetFilters() }
                .keyboardShortcut("r", modifiers: [.command, .shift])
                .disabled(!store.isFiltered)
        }
        CommandGroup(before: .windowList) {
            Button("Ask About Phones…") { openWindow(id: "ask") }
                .keyboardShortcut("k", modifiers: .command)
            Divider()
        }
    }
}
