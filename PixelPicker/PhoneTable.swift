import SwiftUI

struct PhoneTable: View {
    @Environment(PhoneStore.self) private var store
    @Environment(\.openURL) private var openURL
    @Binding var selection: Phone.ID?
    @Binding var showDetail: Bool
    /// Chip, RAM and Screen hide while the details pane is open, since it shows them,
    /// so the table still fits the window.
    @State private var columns = TableColumnCustomization<Phone>()
    private static let detailColumns = ["chip", "ram", "screen"]

    var body: some View {
        let phones = store.visiblePhones

        VStack(spacing: 0) {
            Table(phones, selection: $selection, columnCustomization: $columns) {
                TableColumn("Model") { phone in
                    ModelCell(phone: phone)
                }
                .width(min: 120, ideal: 150)

                TableColumn("Chip") { phone in
                    Text(phone.chip)
                }
                .width(min: 70, ideal: 85)
                .customizationID("chip")

                TableColumn("RAM") { phone in
                    Text(phone.ram).monospacedDigit()
                }
                .width(min: 85, ideal: 95)
                .customizationID("ram")

                TableColumn("Heat") { phone in
                    RatingView(kind: .heat, value: phone.heat)
                }
                .width(min: 110, ideal: 115)

                TableColumn("Speed") { phone in
                    RatingView(kind: .speed, value: phone.speed)
                }
                .width(min: 105, ideal: 110)

                TableColumn("Screen") { phone in
                    Text(phone.screen).monospacedDigit()
                }
                .width(min: 60, ideal: 85)
                .customizationID("screen")

                TableColumn("Price") { phone in
                    Text(phone.launchPrice.dollars).monospacedDigit()
                }
                .width(min: 60, ideal: 65)
            }
            .onChange(of: showDetail, initial: true) { _, isOpen in
                for id in Self.detailColumns {
                    columns[visibility: id] = isOpen ? .hidden : .automatic
                }
            }
            .contextMenu(forSelectionType: Phone.ID.self) { ids in
                if let id = ids.first, let phone = store.phone(withID: id) {
                    Button("Show Details") { showDetail = true }
                    Divider()
                    ForEach(Retailer.allCases) { retailer in
                        Button("Buy at \(retailer.name)") {
                            openURL(retailer.url(for: phone))
                        }
                    }
                }
            } primaryAction: { ids in
                if !ids.isEmpty { showDetail = true }
            }
            .overlay {
                if let error = store.loadError {
                    ContentUnavailableView(
                        "Couldn’t Load the Phone List",
                        systemImage: "exclamationmark.triangle",
                        description: Text(error)
                    )
                } else if phones.isEmpty {
                    ContentUnavailableView {
                        Label("No Phones Match", systemImage: "line.3.horizontal.decrease.circle")
                    } description: {
                        Text("No phones match these filters.")
                    } actions: {
                        Button("Reset Filters") { store.resetFilters() }
                            .buttonStyle(.glass)
                    }
                }
            }

            Divider()

            Text("Heat and speed are rough scores from published reviews and benchmarks, not lab measurements. Prices are US launch prices; check each store for current prices.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
        }
    }
}

/// Model name with its type underneath. Folding and A-series get a tag.
struct ModelCell: View {
    let phone: Phone

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(phone.name)
                .fontWeight(.semibold)
            KindLabel(kind: phone.type)
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }
}

struct KindLabel: View {
    let kind: Phone.Kind
    var font: Font = .caption
    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        if kind.isTagged {
            Text(kind.label)
                .font(font.weight(.semibold))
                .padding(.horizontal, 7)
                .padding(.vertical, 1)
                .foregroundStyle(tagForeground)
                .background(tagBackground, in: .capsule)
        } else {
            Text(kind.label)
                .font(font)
                .foregroundStyle(.secondary)
        }
    }

    // In a selected row the background is the accent color, so switch to white.
    private var tagForeground: AnyShapeStyle {
        if prominence == .increased { return AnyShapeStyle(.white) }
        return kind == .fold ? AnyShapeStyle(.tint) : AnyShapeStyle(.primary)
    }

    private var tagBackground: AnyShapeStyle {
        if prominence == .increased { return AnyShapeStyle(Color.white.opacity(0.22)) }
        return kind == .fold ? AnyShapeStyle(Color.accentColor.opacity(0.16)) : AnyShapeStyle(.quaternary)
    }
}
