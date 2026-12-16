import SwiftUI

struct ContentView: View {
    @Environment(PhoneStore.self) private var store
    @Environment(\.openWindow) private var openWindow
    @State private var showDetail = false

    var body: some View {
        @Bindable var store = store

        NavigationSplitView {
            FilterSidebar()
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 300)
        } detail: {
            PhoneTable(selection: $store.selection, showDetail: $showDetail)
                .inspector(isPresented: $showDetail) {
                    DetailPane(phone: store.phone(withID: store.selection))
                        .inspectorColumnWidth(min: 270, ideal: 300, max: 420)
                }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            openWindow(id: "ask")
                        } label: {
                            Label("Ask", systemImage: "sparkles")
                                .labelStyle(.titleAndIcon)
                        }
                        .help("Ask Claude Code or Gemini about these phones")
                    }
                    ToolbarSpacer(.fixed, placement: .primaryAction)
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Picker("Sort By", selection: $store.sort) {
                                ForEach(PhoneSort.allCases) { option in
                                    Text(option.title).tag(option)
                                }
                            }
                            .pickerStyle(.inline)
                        } label: {
                            Label("Sort: \(store.sort.title)", systemImage: "arrow.up.arrow.down")
                                .labelStyle(.titleAndIcon)
                        }
                        .help("Sort the list")
                    }
                    ToolbarSpacer(.fixed, placement: .primaryAction)
                    ToolbarItem(placement: .primaryAction) {
                        Button {
                            showDetail.toggle()
                        } label: {
                            Label(showDetail ? "Hide Details" : "Show Details", systemImage: "sidebar.trailing")
                        }
                        .help(showDetail ? "Hide details" : "Show details")
                    }
                }
        }
        .navigationTitle("Pixel Picker")
        .frame(minWidth: 820, minHeight: 480)
        .onAppear {
            // Used by the automatic screenshots: `-selectPhone "Pixel 10 Pro"` opens with that phone selected.
            if let name = UserDefaults.standard.string(forKey: "selectPhone"), store.phone(withID: name) != nil {
                store.selection = name
            }
        }
        .onChange(of: store.selection) { _, newValue in
            if newValue != nil { showDetail = true }
        }
        .onChange(of: store.visiblePhones.map(\.id)) { _, visibleIDs in
            if let selected = store.selection, !visibleIDs.contains(selected) {
                store.selection = nil
            }
        }
    }
}

#Preview {
    ContentView()
        .environment(PhoneStore())
        .frame(width: 1000, height: 650)
}
