import Foundation

/// One phone, decoded from `phones.json`. To add a phone, add one line to that file.
struct Phone: Codable, Identifiable, Hashable, Sendable {
    enum Kind: String, Codable, Sendable {
        case standard = "std"
        case aSeries = "a"
        case pro
        case proXL = "xl"
        case fold

        var label: String {
            switch self {
            case .standard: "Standard"
            case .aSeries: "A-series"
            case .pro: "Pro"
            case .proXL: "Pro XL"
            case .fold: "Folding"
            }
        }

        /// Folding and A-series phones get a small tag in the list.
        var isTagged: Bool { self == .fold || self == .aSeries }
    }

    let name: String
    let generation: Int
    let type: Kind
    let chip: String
    /// Display string, e.g. "12GB / 16GB".
    let ram: String
    /// Number used for sorting.
    let ramGB: Int
    /// US launch price in dollars.
    let launchPrice: Int
    let screen: String
    /// 1 (cool) to 5 (very hot).
    let heat: Int
    /// 1 (slowest) to 5 (fastest).
    let speed: Int

    var id: String { name }

    static func loadBundled() throws -> [Phone] {
        guard let url = Bundle.main.url(forResource: "phones", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode([Phone].self, from: Data(contentsOf: url))
    }
}

extension Int {
    /// Whole-dollar price, e.g. "$1,099".
    var dollars: String {
        formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }
}
