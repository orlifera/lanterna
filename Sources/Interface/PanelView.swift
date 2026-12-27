import ServiceManagement
import SwiftUI

struct PanelView: View {
    @State private var login = SMAppService.mainApp.status == .enabled
    private func bind<V: Equatable>(_ k: WritableKeyPath<AppState, V>) -> Binding<V> { Binding(get: { store.state[keyPath: k] }, set: { v in store.update { $0[keyPath: k] = v } }) }
    var body: some View {
        let app = Dimmer.shared.app
        VStack(alignment: .leading, spacing: 16) {
            HStack { Text("Lanterna").font(.system(size: 20, weight: .semibold)); Spacer(); Text("⌃⌥L").foregroundStyle(.secondary); Toggle("Dim the background", isOn: bind(\.on)).toggleStyle(.switch).labelsHidden() }
            Level(title: "Dimming", value: bind(\.strength)).disabled(!store.state.on)
            Divider()
            Toggle("Stronger during a Mensola focus session", isOn: bind(\.followFocus))
            if store.state.followFocus { Level(title: Dimmer.shared.focusing ? "While focusing (now)" : "While focusing", value: bind(\.focusStrength)).disabled(!store.state.on) }
            Divider()
            if let app, let id = app.bundleIdentifier, let name = app.localizedName {
                Toggle("Never dim while I use \(name)", isOn: Binding(get: { store.state.skipped.contains(id) }, set: { v in store.update { $0.skipped.removeAll { $0 == id }; if v { $0.skipped.append(id) } } }))
            }
            Toggle("Open at login", isOn: Binding(get: { login }, set: { on in
                guard customData == nil else { return }
                try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister(); login = SMAppService.mainApp.status == .enabled
            }))
            HStack { Spacer(); Button("Quit") { NSApp.terminate(nil) } }
        }.toggleStyle(.checkbox).padding(20).frame(width: 330)
    }
}
private struct Level: View {
    let title: String
    @Binding var value: Double
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack { Text(title); Spacer(); Text(value, format: .percent.precision(.fractionLength(0))).foregroundStyle(.secondary).monospacedDigit() }
            Slider(value: $value, in: 0.1...0.9) { Text(title) }.labelsHidden()
        }
    }
}
