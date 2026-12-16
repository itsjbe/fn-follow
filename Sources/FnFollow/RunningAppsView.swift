import SwiftUI

/// The content of the "Running applications" window: each running app with its three-segment control.
struct RunningAppsView: View {
    let runningApps: RunningApps
    let rules: RuleBook

    var body: some View {
        List(runningApps.apps) { app in
            HStack(spacing: 10) {
                Image(nsImage: app.icon)
                    .resizable()
                    .frame(width: 28, height: 28)
                Text(app.name)
                    .lineLimit(1)
                    .truncationMode(.tail)
                Spacer(minLength: 8)
                ChoicePicker(selection: Binding(
                    get: { rules.choice(for: app) },
                    set: { rules.setChoice($0, for: app) }
                ))
            }
            .padding(.vertical, 2)
        }
        .onAppear { runningApps.reload() }
    }
}
