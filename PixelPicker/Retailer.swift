import Foundation

/// Where the Buy buttons go. Links checked on 2026-12-16.
enum Retailer: String, CaseIterable, Identifiable {
    case googleStore, verizon, amazon, att

    var id: Self { self }

    var name: String {
        switch self {
        case .googleStore: "Google Store"
        case .verizon: "Verizon"
        case .amazon: "Amazon"
        case .att: "AT&T"
        }
    }

    func url(for phone: Phone) -> URL {
        switch self {
        case .googleStore:
            URL(string: "https://store.google.com/us/category/phones?hl=en-US")!
        case .verizon:
            URL(string: "https://www.verizon.com/smartphones/google/")!
        case .amazon:
            Retailer.amazonSearch(for: "Google \(phone.name) unlocked")
        case .att:
            // The general /buy/phones/ page lists every brand; this one is Google only.
            URL(string: "https://www.att.com/buy/phones/browse/google/")!
        }
    }

    private static func amazonSearch(for query: String) -> URL {
        var components = URLComponents(string: "https://www.amazon.com/s")!
        components.queryItems = [URLQueryItem(name: "k", value: query)]
        return components.url!
    }
}
