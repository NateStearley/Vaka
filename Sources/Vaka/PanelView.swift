import VakaCore
import SwiftUI

struct PanelView: View {
    @Bindable var model: AppModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header
            Picker("Stay awake", selection: $model.duration) {
                ForEach(AwakeDuration.allCases) { Text($0.title).tag($0) }
            }
            Divider()
            preventSection
            if model.hasBattery {
                Divider()
                batterySection
            }
            Divider()
            footer
        }
        .toggleStyle(.checkbox)
        .padding(16)
        .frame(width: 320)
        .onAppear { model.loginItem.refresh() }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: StatusIcon.image(for: model.state))
                .resizable()
                .scaledToFit()
                .foregroundStyle(model.state.blocks.isEmpty ? AnyShapeStyle(.secondary) : AnyShapeStyle(.orange))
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
        switch model.state {
        case .off: "Your Mac sleeps as usual."
        case .nothingSelected: "Choose what to prevent below."
        case .paused(.notPluggedIn): "Resumes when you plug in."
        case .paused(.lowBattery(let percent)): "Battery at \(percent)%. Resumes when you plug in."
        case .active:
            if case .until(let end) = model.session {
                "Until \(end.formatted(date: .omitted, time: .shortened))"
            } else {
                "Until you turn it off"
            }
        }
    }

    private var preventSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("Prevent")
            // Shown checked and locked when another choice already includes it.
            Toggle("System sleep", isOn: model.settings.systemSleepIsImplied
                ? .constant(true) : $model.settings.preventsSystemSleep)
                .disabled(model.settings.systemSleepIsImplied)
            Toggle("Display sleep", isOn: $model.settings.preventsDisplaySleep)
            if model.hasLid {
                Toggle("Sleep when the lid is closed", isOn: Binding(
                    get: { model.settings.preventsLidSleep },
                    set: { model.setPreventsLidSleep($0) }))
                if model.settings.preventsLidSleep {
                    LidHelperNotice(helper: model.lidHelper).padding(.leading, 20)
                }
            }
        }
    }

    private var batterySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionTitle("On battery")
            Toggle("Only stay awake while plugged in", isOn: $model.settings.onlyWhilePluggedIn)
            Group {
                Toggle("Pause when the battery is low", isOn: $model.settings.pausesOnLowBattery)
                HStack {
                    Slider(value: threshold, in: thresholdBounds, step: 5) { Text("Low battery level") }
                        .labelsHidden()
                    Text("\(model.settings.lowBatteryThreshold)%")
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

    private var threshold: Binding<Double> {
        Binding(
            get: { Double(model.settings.lowBatteryThreshold) },
            set: { model.settings.lowBatteryThreshold = Int($0) })
    }

    private var thresholdBounds: ClosedRange<Double> {
        let range = AwakeSettings.thresholdRange
        return Double(range.lowerBound)...Double(range.upperBound)
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Toggle("Open at login", isOn: Binding(
                    get: { model.loginItem.isEnabled },
                    set: { model.loginItem.setEnabled($0) }))
                Spacer()
                Button("Quit") { NSApplication.shared.terminate(nil) }
                    .keyboardShortcut("q")
            }
            if let error = model.loginItem.error {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
    }
}

private struct SectionTitle: View {
    let title: String
    init(_ title: String) { self.title = title }

    var body: some View {
        Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Says plainly whether closing the lid is covered yet, and what to do if not.
private struct LidHelperNotice: View {
    let helper: LidHelper

    var body: some View {
        switch helper.status {
        case .ready:
            if helper.isHolding {
                Text("You can close the lid now.").font(.caption).foregroundStyle(.secondary)
            }
        case .notInstalled:
            notice("This needs a small helper that runs in the background.", button: "Set Up") { helper.install() }
        case .needsApproval:
            notice("Not working yet. Allow Vaka in System Settings to finish.", button: "Open System Settings") {
                helper.openSystemSettings()
            }
        case .failed(let message):
            notice("Closing the lid will still cause sleep. \(message)", button: "Try Again") { helper.install() }
        }
    }

    private func notice(_ text: String, button: String, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .symbolRenderingMode(.multicolor)
                .fixedSize(horizontal: false, vertical: true)
            Button(button, action: action).controlSize(.small)
        }
    }
}
