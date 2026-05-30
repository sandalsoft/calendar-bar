import SwiftUI

struct SettingsSheetView: View {
    @ObservedObject var model: AppModel
    @EnvironmentObject private var settingsStore: SettingsStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                Text("Settings")
                    .font(.title2.weight(.semibold))
                Spacer()
                Button {
                    dismiss()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                }
                .buttonStyle(.plain)
            }

            Toggle("Launch at login", isOn: launchAtLoginBinding)

            VStack(alignment: .leading, spacing: 6) {
                Text("Menu bar title length")
                    .font(.headline)
                Stepper(value: maxLengthBinding, in: AppConstants.minMenuTitleLength...AppConstants.maxMenuTitleLength) {
                    Text("\(settingsStore.maxMenuBarTitleLength) characters")
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Calendars")
                    .font(.headline)
                CalendarChecklistView(model: model)
                    .frame(height: 150)
                    .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8))
            }

            if !model.authorizationState.isUsable {
                HStack {
                    Text(model.authorizationState.label)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Button("Open System Settings") {
                        model.openCalendarPrivacySettings()
                    }
                }
            }

            if let error = model.settingsError {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            Divider()

            HStack {
                Spacer()
                Button("Quit CalBar", role: .destructive) {
                    dismiss()
                    DispatchQueue.main.async {
                        model.quitApp()
                    }
                }
            }
        }
        .padding(20)
    }

    private var launchAtLoginBinding: Binding<Bool> {
        Binding(
            get: { settingsStore.launchAtLoginEnabled },
            set: { model.setLaunchAtLogin($0) }
        )
    }

    private var maxLengthBinding: Binding<Int> {
        Binding(
            get: { settingsStore.maxMenuBarTitleLength },
            set: { model.setMaxMenuTitleLength($0) }
        )
    }
}
