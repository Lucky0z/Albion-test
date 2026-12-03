import Foundation
import Combine

struct MapDataset: Codable {
    var mapName: String
    var updatedAt: Date?
    var entities: [MapEntity]
}

struct MapEntity: Codable, Identifiable, Hashable {
    var id: UUID = UUID()
    var kind: EntityKind
    var name: String
    /// Normalized map coordinates, from 0.0 to 1.0.
    var x: Double
    var y: Double
    var tier: Int?
    var rarity: String?
    var enchantment: Int?
    var quantity: Int?
    var isVisibleInSource: Bool = true

    enum CodingKeys: String, CodingKey {
        case id, kind, name, x, y, tier, rarity, enchantment, quantity, isVisibleInSource
    }

    init(id: UUID = UUID(), kind: EntityKind, name: String, x: Double, y: Double,
         tier: Int? = nil, rarity: String? = nil, enchantment: Int? = nil,
         quantity: Int? = nil, isVisibleInSource: Bool = true) {
        self.id = id; self.kind = kind; self.name = name
        self.x = min(max(x, 0), 1); self.y = min(max(y, 0), 1)
        self.tier = tier; self.rarity = rarity; self.enchantment = enchantment
        self.quantity = quantity; self.isVisibleInSource = isVisibleInSource
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        kind = try container.decode(EntityKind.self, forKey: .kind)
        name = try container.decode(String.self, forKey: .name)
        x = min(max(try container.decode(Double.self, forKey: .x), 0), 1)
        y = min(max(try container.decode(Double.self, forKey: .y), 0), 1)
        tier = try container.decodeIfPresent(Int.self, forKey: .tier)
        rarity = try container.decodeIfPresent(String.self, forKey: .rarity)
        enchantment = try container.decodeIfPresent(Int.self, forKey: .enchantment)
        quantity = try container.decodeIfPresent(Int.self, forKey: .quantity)
        isVisibleInSource = try container.decodeIfPresent(Bool.self, forKey: .isVisibleInSource) ?? true
    }
}

enum EntityKind: String, Codable, CaseIterable, Identifiable {
    case resource, player, landmark
    var id: String { rawValue }
    var title: String {
        switch self {
        case .resource: "Coleta"
        case .player: "Jogador"
        case .landmark: "Marco"
        }
    }
    var symbol: String {
        switch self {
        case .resource: "leaf.fill"
        case .player: "person.fill"
        case .landmark: "mappin.and.ellipse"
        }
    }
}

@MainActor
final class TrackerStore: ObservableObject {
    @Published var dataset = MapDataset(mapName: "Mapa de demonstração", updatedAt: Date(), entities: Self.demoEntities)
    @Published var showResources = true
    @Published var showPlayers = true
    @Published var showLandmarks = true
    @Published var selectedTiers: Set<Int> = Set(1...8)
    @Published var selectedEnchantments: Set<Int> = [0, 1, 2, 3]
    @Published var selectedRarities: Set<String> = ["Comum", "Incomum", "Raro", "Excepcional", "Lendário"]
    @Published var searchText = ""
    @Published var zoom: Double = 1

    var filteredEntities: [MapEntity] {
        dataset.entities.filter { entity in
            guard entity.isVisibleInSource else { return false }
            switch entity.kind {
            case .resource:
                guard showResources else { return false }
                if let tier = entity.tier, !selectedTiers.contains(tier) { return false }
                if let rarity = entity.rarity, !selectedRarities.contains(rarity) { return false }
                if let enchantment = entity.enchantment, !selectedEnchantments.contains(enchantment) { return false }
            case .player: guard showPlayers else { return false }
            case .landmark: guard showLandmarks else { return false }
            }
            return searchText.isEmpty || entity.name.localizedCaseInsensitiveContains(searchText)
        }
    }

    func importJSON(from url: URL) throws {
        let access = url.startAccessingSecurityScopedResource()
        defer { if access { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let imported = try decoder.decode(MapDataset.self, from: data)
        guard !imported.entities.isEmpty else { throw ImportError.emptyDataset }
        dataset = imported
    }

    enum ImportError: LocalizedError {
        case emptyDataset
        var errorDescription: String? { "O arquivo não contém entidades para exibir." }
    }

    static let demoEntities: [MapEntity] = [
        .init(kind: .resource, name: "Minério de titânio", x: 0.22, y: 0.28, tier: 6, rarity: "Raro", enchantment: 2, quantity: 3),
        .init(kind: .resource, name: "Madeira de cedro", x: 0.67, y: 0.34, tier: 5, rarity: "Incomum", enchantment: 1, quantity: 5),
        .init(kind: .resource, name: "Fibra de algodão", x: 0.42, y: 0.73, tier: 4, rarity: "Comum", enchantment: 0, quantity: 4),
        .init(kind: .resource, name: "Rocha", x: 0.81, y: 0.77, tier: 7, rarity: "Excepcional", enchantment: 3, quantity: 2),
        .init(kind: .player, name: "Jogador visível A", x: 0.51, y: 0.48),
        .init(kind: .player, name: "Jogador visível B", x: 0.57, y: 0.55),
        .init(kind: .landmark, name: "Entrada da região", x: 0.12, y: 0.56)
    ]
}
