import SwiftUI

@main
struct VakaApp: App {
    @State private var model = AppModel()

    var body: some Scene {
        MenuBarExtra {
            PanelView(model: model)
        } label: {
            Image(nsImage: StatusIcon.image(for: model.state))
                .accessibilityLabel("Vaka: \(model.state.title)")
        }
        .menuBarExtraStyle(.window)
    }
}
