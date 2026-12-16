import SwiftUI

/// Two segments: media keys (sun) or F-keys ("fn").
struct ModePicker: View {
    @Binding var selection: FnMode

    var body: some View {
        Picker("Mode", selection: $selection) {
            Image(systemName: FnMode.mediaKeys.symbolName)
                .accessibilityLabel("Media keys")
                .tag(FnMode.mediaKeys)
            Text("fn")
                .accessibilityLabel("F-keys")
                .tag(FnMode.functionKeys)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 84)
    }
}

/// Three segments: use the default mode (minus), media keys (sun) or F-keys ("fn").
struct ChoicePicker: View {
    @Binding var selection: AppChoice

    var body: some View {
        Picker("Mode", selection: $selection) {
            Image(systemName: "minus.circle")
                .accessibilityLabel("Use default mode")
                .tag(AppChoice.useDefault)
            Image(systemName: FnMode.mediaKeys.symbolName)
                .accessibilityLabel("Media keys")
                .tag(AppChoice.mediaKeys)
            Text("fn")
                .accessibilityLabel("F-keys")
                .tag(AppChoice.functionKeys)
        }
        .pickerStyle(.segmented)
        .labelsHidden()
        .frame(width: 120)
    }
}
