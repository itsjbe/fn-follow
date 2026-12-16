import SwiftUI

/// The content of the "Manage rules" window: every rule with its two-segment control and a remove button.
struct RulesView: View {
    let rules: RuleBook

    var body: some View {
        if rules.rules.isEmpty {
            ContentUnavailableView(
                "No rules",
                systemImage: "list.bullet",
                description: Text("Apps without a rule use the default mode. Set one from the menu or from Running applications.")
            )
        } else {
            List(rules.rules) { rule in
                HStack(spacing: 10) {
                    Image(nsImage: rule.app.icon)
                        .resizable()
                        .frame(width: 28, height: 28)
                    Text(rule.app.name)
                        .lineLimit(1)
                        .truncationMode(.tail)
                    Spacer(minLength: 8)
                    ModePicker(selection: Binding(
                        get: { rule.mode },
                        set: { rules.setMode($0, for: rule) }
                    ))
                    Button {
                        rules.remove(rule)
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                    }
                    .buttonStyle(.borderless)
                    .help("Remove rule")
                    .accessibilityLabel("Remove rule for \(rule.app.name)")
                }
                .padding(.vertical, 2)
            }
        }
    }
}
