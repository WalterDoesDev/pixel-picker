import Foundation
import Observation
import SwiftUI

enum TypeFilter: String, CaseIterable, Identifiable {
    case all, notFolding, aSeries, folding

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .notFolding: "Not folding"
        case .aSeries: "A-series only"
        case .folding: "Folding only"
        }
    }

    func matches(_ kind: Phone.Kind) -> Bool {
        switch self {
        case .all: true
        case .notFolding: kind != .fold
        case .aSeries: kind == .aSeries
        case .folding: kind == .fold
        }
    }
}

enum PhoneSort: String, CaseIterable, Identifiable {
    case newest, coolest, fastest, mostRAM, lowestPrice

    var id: Self { self }

    var title: String {
        switch self {
        case .newest: "Newest"
        case .coolest: "Coolest"
        case .fastest: "Fastest"
        case .mostRAM: "Most RAM"
        case .lowestPrice: "Lowest Price"
        }
    }

    var shortcut: KeyEquivalent {
        switch self {
        case .newest: "1"
        case .coolest: "2"
        case .fastest: "3"
        case .mostRAM: "4"
        case .lowestPrice: "5"
        }
    }

    /// Returns true/false when the sort key decides the order, nil on a tie.
    /// Ties are broken by price, then by the order in phones.json.
    func ordered(_ a: Phone, _ b: Phone) -> Bool? {
        switch self {
        case .newest where a.generation != b.generation: return a.generation > b.generation
        case .coolest where a.heat != b.heat: return a.heat < b.heat
        case .fastest where a.speed != b.speed: return a.speed > b.speed
        case .mostRAM where a.ramGB != b.ramGB: return a.ramGB > b.ramGB
        default: break
        }
        if a.launchPrice != b.launchPrice { return a.launchPrice < b.launchPrice }
        return nil
    }
}

@MainActor
@Observable
final class PhoneStore {
    static let priceLimits = [500, 800, 1000, 1200, 1500]

    let allPhones: [Phone]
    let loadError: String?

    /// nil means all generations.
    var generation: Int? = nil
    var typeFilter: TypeFilter = .all
    /// nil means any price.
    var maxPrice: Int? = nil
    var sort: PhoneSort = .newest
    /// The phone selected in the table, if any.
    var selection: Phone.ID? = nil

    init() {
        do {
            allPhones = try Phone.loadBundled()
            loadError = nil
        } catch {
            allPhones = []
            loadError = error.localizedDescription
        }
    }

    /// Generations present in the data, oldest first.
    var generations: [Int] {
        Array(Set(allPhones.map(\.generation))).sorted()
    }

    var isFiltered: Bool {
        generation != nil || typeFilter != .all || maxPrice != nil
    }

    func resetFilters() {
        generation = nil
        typeFilter = .all
        maxPrice = nil
    }

    var visiblePhones: [Phone] {
        allPhones.enumerated()
            .filter { _, phone in
                (generation == nil || phone.generation == generation)
                    && typeFilter.matches(phone.type)
                    && phone.launchPrice <= (maxPrice ?? .max)
            }
            .sorted { a, b in
                sort.ordered(a.element, b.element) ?? (a.offset < b.offset)
            }
            .map(\.element)
    }

    func phone(withID id: Phone.ID?) -> Phone? {
        guard let id else { return nil }
        return allPhones.first { $0.id == id }
    }
}
