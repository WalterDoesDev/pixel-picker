import SwiftUI

struct FilterSidebar: View {
    @Environment(PhoneStore.self) private var store
    @Namespace private var glassNamespace

    var body: some View {
        @Bindable var store = store

        Form {
            Section("Generation") {
                Picker("Generation", selection: $store.generation) {
                    Text("All").tag(Int?.none)
                    ForEach(store.generations, id: \.self) { generation in
                        Text(verbatim: "\(generation)")
                            .accessibilityLabel("Pixel \(generation)")
                            .tag(Int?.some(generation))
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
            }

            Section("Type") {
                Picker("Type", selection: $store.typeFilter) {
                    ForEach(TypeFilter.allCases) { filter in
                        Text(filter.title).tag(filter)
                    }
                }
                .pickerStyle(.radioGroup)
                .labelsHidden()
            }

            Section("Max Price") {
                Picker("Max Price", selection: $store.maxPrice) {
                    Text("Any").tag(Int?.none)
                    ForEach(PhoneStore.priceLimits, id: \.self) { limit in
                        Text(limit.dollars).tag(Int?.some(limit))
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
            }
        }
        .formStyle(.grouped)
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom) {
            countBar
        }
    }

    /// "N of 17 phones", with a Reset button that morphs out of it when a filter is on.
    private var countBar: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                Text("\(store.visiblePhones.count) of \(store.allPhones.count) phones")
                    .monospacedDigit()
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .glassEffect(.regular, in: .capsule)
                    .glassEffectID("count", in: glassNamespace)

                if store.isFiltered {
                    Button {
                        store.resetFilters()
                    } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .contentShape(.capsule)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .capsule)
                    .glassEffectID("reset", in: glassNamespace)
                    .help("Show all phones again")
                }
            }
        }
        .animation(.smooth, value: store.isFiltered)
        .frame(maxWidth: .infinity)
        .padding(12)
    }
}
