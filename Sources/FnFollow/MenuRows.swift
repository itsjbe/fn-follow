import SwiftUI

/// The first row of the menu: "Default mode" with its two-segment control.
struct DefaultModeRow: View {
    let rules: RuleBook

    var body: some View {
        HStack {
            Text("Default mode").fontWeight(.semibold)
            Spacer()
            ModePicker(selection: Bindable(rules).defaultMode)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .frame(width: MenuRows.width)
    }
}

/// The app in front: icon, name, and the three-segment control for its rule.
struct FrontmostAppRow: View {
    let app: AppIdentity
    let rules: RuleBook

    var body: some View {
        HStack(spacing: 10) {
            Image(nsImage: app.icon)
                .resizable()
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 4) {
                Text(app.name)
                    .fontWeight(.semibold)
                    .lineLimit(1)
                    .truncationMode(.tail)
                ChoicePicker(selection: Binding(
                    get: { rules.choice(for: app) },
                    set: { rules.setChoice($0, for: app) }
                ))
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .frame(width: MenuRows.width)
    }
}

enum MenuRows {
    /// Width of the content of both custom rows, so the menu is as wide as it needs to be.
    static let width: CGFloat = 260
}
