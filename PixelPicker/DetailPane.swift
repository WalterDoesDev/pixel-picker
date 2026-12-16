import SwiftUI

struct DetailPane: View {
    let phone: Phone?

    var body: some View {
        if let phone {
            PhoneDetail(phone: phone)
                .id(phone.id)
        } else {
            ContentUnavailableView(
                "No Phone Selected",
                systemImage: "smartphone",
                description: Text("Select a phone in the list.")
            )
        }
    }
}

struct PhoneDetail: View {
    let phone: Phone

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(phone.name)
                        .font(.largeTitle.weight(.bold))
                        .fixedSize(horizontal: false, vertical: true)
                    KindLabel(kind: phone.type, font: .callout)
                }

                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
                    specRow("Price") {
                        Text(phone.launchPrice.dollars)
                            .monospacedDigit()
                            .fontWeight(.semibold)
                    }
                    specRow("Chip") { Text(phone.chip) }
                    specRow("RAM") { Text(phone.ram).monospacedDigit() }
                    specRow("Screen") { Text(phone.screen).monospacedDigit() }
                    specRow("Heat") { RatingView(kind: .heat, value: phone.heat, large: true) }
                    specRow("Speed") { RatingView(kind: .speed, value: phone.speed, large: true) }
                }
                .font(.title3)

                VStack(alignment: .leading, spacing: 10) {
                    Text("Buy")
                        .font(.headline)
                    BuyButtons(phone: phone)
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func specRow(_ title: String, @ViewBuilder value: () -> some View) -> some View {
        GridRow {
            Text(title)
                .foregroundStyle(.secondary)
                .gridColumnAlignment(.trailing)
            value()
        }
    }
}

/// Four Liquid Glass buttons that open each store in the default browser.
struct BuyButtons: View {
    let phone: Phone
    @Environment(\.openURL) private var openURL

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            VStack(spacing: 10) {
                ForEach(Retailer.allCases) { retailer in
                    if retailer == .googleStore {
                        button(for: retailer).buttonStyle(.glassProminent)
                    } else {
                        button(for: retailer).buttonStyle(.glass)
                    }
                }
            }
        }
        .controlSize(.large)
    }

    private func button(for retailer: Retailer) -> some View {
        Button {
            openURL(retailer.url(for: phone))
        } label: {
            HStack {
                Text(retailer.name)
                Spacer(minLength: 8)
                Image(systemName: "arrow.up.forward")
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity)
        }
        .accessibilityLabel("Buy \(phone.name) at \(retailer.name)")
        .accessibilityHint("Opens in your web browser")
        .help("Open \(retailer.name) in your browser")
    }
}

#Preview {
    DetailPane(phone: PhoneStore().allPhones.last)
        .frame(width: 320, height: 640)
}
