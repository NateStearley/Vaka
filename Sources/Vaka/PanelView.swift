import ServiceManagement
import SwiftUI

struct PanelView: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            Picker("Stay awake", selection: $model.settings.durationMinutes) {
                Text("Until I turn it off").tag(Int?.none)
                ForEach([30, 60, 120, 240, 480], id: \.self) { minutes in
                    Text(Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .wide)))
                        .tag(Int?.some(minutes))
                }
            }
            Divider()
            preventSection
            if isLaptop {
                Divider()
                batterySection
            }
            Divider()
            HStack(alignment: .top) {
                LoginToggle()
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            }
        }
        .toggleStyle(.checkbox)
        .padding(16)
        .frame(width: 320)
    }

    /// Every Mac with a battery has a lid, and no other Mac does.
    private var isLaptop: Bool { model.power.batteryPercent != nil }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: StatusIcon.image(for: model.state))
                .resizable()
                .scaledToFit()
                .foregroundStyle(model.state == .active ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                .frame(width: 30)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(model.state.title).font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            Toggle("Keep this Mac awake", isOn: $model.isOn)
                .toggleStyle(.switch)
                .labelsHidden()
        }
    }

    private var detail: String {
        guard model.isApplied else { return "macOS refused the change, so sleep may not behave as shown." }
        switch model.state {
        case .off: return "Your Mac sleeps as usual."
        case .nothingSelected: return "Choose what to prevent below."
        case .waitingForPower: return "Resumes when you plug in."
        case .lowBattery(let percent): return "Battery at \(percent)%. Resumes when you plug in."
        case .active:
            guard case .until(let end) = model.session else { return "Until you turn it off" }
            return "Until \(end.formatted(date: .omitted, time: .shortened))"
        }
    }

    private var preventSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Prevent")
            // Shown checked and locked when another choice already includes it.
            Toggle("System sleep", isOn: model.settings.impliesSystemAwake
                ? .constant(true) : $model.settings.preventsSystemSleep)
                .disabled(model.settings.impliesSystemAwake)
            Toggle("Display sleep", isOn: $model.settings.preventsDisplaySleep)
            if isLaptop {
                Toggle("Sleep when the lid is closed", isOn: $model.settings.preventsLidSleep)
            }
        }
    }

    private var batterySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("On battery")
            Toggle("Only stay awake while plugged in", isOn: $model.settings.onlyWhilePluggedIn)
            Group {
                Toggle("Pause when the battery is low", isOn: $model.settings.pausesOnLowBattery)
                HStack {
                    Slider(value: $model.settings.lowBatteryThreshold, in: 5...50, step: 5) {
                        Text("Low battery level")
                    }
                    .labelsHidden()
                    Text("\(Int(model.settings.lowBatteryThreshold))%")
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }
                .padding(.leading, 20)
                .disabled(!model.settings.pausesOnLowBattery)
            }
            // Never reached on battery when plugging in is already required.
            .disabled(model.settings.onlyWhilePluggedIn)
        }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}

private struct LoginToggle: View {
    @State private var isEnabled = false
    @State private var error: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Toggle("Open at login", isOn: Binding(get: { isEnabled }, set: setEnabled))
            if let error {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
        // The user can also change this in System Settings.
        .onAppear { isEnabled = SMAppService.mainApp.status == .enabled }
    }

    private func setEnabled(_ enable: Bool) {
        do {
            try enable ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        isEnabled = SMAppService.mainApp.status == .enabled
    }
}
