import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var store: TrackerStore
    @State private var showingImporter = false
    @State private var showingFilters = false
    @State private var importMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    MiniMapView(entities: store.filteredEntities, zoom: store.zoom)
                        .frame(height: 330)
                    controls
                    entityList
                }
                .padding()
            }
            .background(Color(red: 0.055, green: 0.07, blue: 0.09))
            .navigationTitle("Albion Companion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingImporter = true } label: { Image(systemName: "square.and.arrow.down") }
                        .accessibilityLabel("Importar mapa JSON")
                }
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingFilters = true } label: { Image(systemName: "slider.horizontal.3") }
                        .accessibilityLabel("Filtros")
                }
            }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
                do {
                    let url = try result.get()
                    try store.importJSON(from: url)
                    importMessage = "Mapa importado: \(store.dataset.mapName)"
                } catch {
                    importMessage = "Falha na importação: \(error.localizedDescription)"
                }
            }
            .sheet(isPresented: $showingFilters) { FilterSheet().environmentObject(store) }
            .alert("Importação", isPresented: Binding(get: { importMessage != nil }, set: { if !$0 { importMessage = nil } })) {
                Button("OK", role: .cancel) { importMessage = nil }
            } message: { Text(importMessage ?? "") }
        }
        .tint(.green)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(store.dataset.mapName).font(.headline)
                    Text("Companion independente · dados importados").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(store.filteredEntities.count) itens")
                    .font(.caption.weight(.semibold)).padding(.horizontal, 10).padding(.vertical, 6)
                    .background(.green.opacity(0.15), in: Capsule()).foregroundStyle(.green)
            }
            Text("O mapa inicial é demonstrativo. Importe um JSON com coordenadas para exibir dados reais que você tenha autorização para usar.")
                .font(.caption).foregroundStyle(.secondary)
        }
        .padding(14).background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
    }

    private var controls: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("CAMADAS").font(.caption.weight(.bold)).foregroundStyle(.secondary)
            Toggle("Coletas", isOn: $store.showResources)
            Toggle("Jogadores visíveis na fonte", isOn: $store.showPlayers)
            Toggle("Marcos", isOn: $store.showLandmarks)
            Divider().overlay(.white.opacity(0.1))
            HStack {
                Label("Zoom", systemImage: "plus.magnifyingglass")
                Slider(value: $store.zoom, in: 0.75...2.5)
                Text(String(format: "%.1fx", store.zoom)).monospacedDigit().frame(width: 42)
            }
        }
        .font(.subheadline)
        .padding(14).background(Color.white.opacity(0.055), in: RoundedRectangle(cornerRadius: 16))
    }

    private var entityList: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("ITENS NO MAPA").font(.caption.weight(.bold)).foregroundStyle(.secondary)
                Spacer()
                TextField("Buscar", text: $store.searchText)
                    .textFieldStyle(.roundedBorder).frame(maxWidth: 150)
            }
            if store.filteredEntities.isEmpty {
                Text("Nenhum item corresponde aos filtros.").font(.subheadline).foregroundStyle(.secondary).padding(.vertical, 18)
            } else {
                ForEach(store.filteredEntities) { entity in
                    HStack(spacing: 10) {
                        Image(systemName: entity.kind.symbol).foregroundStyle(color(for: entity)).frame(width: 24)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(entity.name).font(.subheadline.weight(.medium))
                            Text(detail(for: entity)).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(Int(entity.x * 100)), \(Int(entity.y * 100))")
                            .font(.caption.monospacedDigit()).foregroundStyle(.tertiary)
                    }
                    .padding(11).background(Color.white.opacity(0.045), in: RoundedRectangle(cornerRadius: 12))
                }
            }
        }
    }

    private func detail(for entity: MapEntity) -> String {
        guard entity.kind == .resource else { return entity.kind.title }
        let tier = entity.tier.map { "T\($0)" } ?? "Tier —"
        let enchant = entity.enchantment.map { ".\($0)" } ?? ""
        return [tier + enchant, entity.rarity ?? "Raridade —", entity.quantity.map { "Qtd. \($0)" } ?? ""].filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func color(for entity: MapEntity) -> Color {
        switch entity.kind {
        case .resource: .green
        case .player: .red
        case .landmark: .yellow
        }
    }
}

struct MiniMapView: View {
    let entities: [MapEntity]
    let zoom: Double

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            ZStack {
                RoundedRectangle(cornerRadius: 18).fill(Color(red: 0.12, green: 0.17, blue: 0.15))
                Canvas { context, canvasSize in
                    var grid = Path()
                    stride(from: 0.0, through: 1.0, by: 0.1).forEach { step in
                        let x = canvasSize.width * step
                        let y = canvasSize.height * step
                        grid.move(to: CGPoint(x: x, y: 0)); grid.addLine(to: CGPoint(x: x, y: canvasSize.height))
                        grid.move(to: CGPoint(x: 0, y: y)); grid.addLine(to: CGPoint(x: canvasSize.width, y: y))
                    }
                    context.stroke(grid, with: .color(.white.opacity(0.07)), lineWidth: 1)
                    for entity in entities {
                        let point = CGPoint(x: canvasSize.width * (0.5 + (entity.x - 0.5) * zoom),
                                            y: canvasSize.height * (0.5 + (entity.y - 0.5) * zoom))
                        guard point.x >= 0, point.x <= canvasSize.width, point.y >= 0, point.y <= canvasSize.height else { continue }
                        let color: Color = entity.kind == .player ? .red : (entity.kind == .landmark ? .yellow : .green)
                        let radius: CGFloat = entity.kind == .player ? 6 : 5
                        let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                        context.fill(Path(ellipseIn: rect), with: .color(color))
                    }
                }
                VStack {
                    HStack {
                        Text("MAPA").font(.caption2.weight(.bold)).tracking(1.5)
                        Spacer()
                        Image(systemName: "location.north.fill").font(.caption)
                    }
                    Spacer()
                    HStack(spacing: 12) {
                        legend(.green, "Coleta"); legend(.red, "Jogador"); legend(.yellow, "Marco")
                        Spacer()
                    }
                }
                .padding(14).foregroundStyle(.white.opacity(0.8))
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.1), lineWidth: 1))
        }
    }

    private func legend(_ color: Color, _ title: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(title).font(.system(size: 10, weight: .medium))
        }
    }
}

struct FilterSheet: View {
    @EnvironmentObject private var store: TrackerStore
    @Environment(\.dismiss) private var dismiss
    private let rarities = ["Comum", "Incomum", "Raro", "Excepcional", "Lendário"]

    var body: some View {
        NavigationStack {
            Form {
                Section("Tier") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
                        ForEach(1...8, id: \.self) { tier in
                            selectionChip("T\(tier)", selected: store.selectedTiers.contains(tier)) {
                                toggle(tier, in: &store.selectedTiers)
                            }
                        }
                    }.padding(.vertical, 4)
                }
                Section("Encantamento") {
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4)) {
                        ForEach(0...3, id: \.self) { value in
                            selectionChip(value == 0 ? "Normal" : ".\(value)", selected: store.selectedEnchantments.contains(value)) {
                                toggle(value, in: &store.selectedEnchantments)
                            }
                        }
                    }.padding(.vertical, 4)
                }
                Section("Raridade") {
                    ForEach(rarities, id: \.self) { rarity in
                        Toggle(rarity, isOn: Binding(get: { store.selectedRarities.contains(rarity) }, set: { enabled in
                            if enabled { store.selectedRarities.insert(rarity) } else { store.selectedRarities.remove(rarity) }
                        }))
                    }
                }
                Section {
                    Button("Selecionar tudo") {
                        store.selectedTiers = Set(1...8)
                        store.selectedEnchantments = Set(0...3)
                        store.selectedRarities = Set(rarities)
                    }
                }
            }
            .navigationTitle("Filtros de coleta")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Concluir") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }

    private func selectionChip(_ title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).font(.caption.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 9)
                .background(selected ? Color.green.opacity(0.22) : Color.secondary.opacity(0.12), in: RoundedRectangle(cornerRadius: 9))
                .overlay(RoundedRectangle(cornerRadius: 9).stroke(selected ? Color.green : Color.clear, lineWidth: 1))
                .foregroundStyle(selected ? Color.green : Color.primary)
        }.buttonStyle(.plain)
    }

    private func toggle<T: Hashable>(_ value: T, in set: inout Set<T>) {
        if set.contains(value) { set.remove(value) } else { set.insert(value) }
    }
}
