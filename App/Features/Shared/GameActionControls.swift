import SwiftUI

struct GameActionButton: View {
    let title: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .labelStyle(.titleAndIcon)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
        }
        .gamePrimaryButton()
        .controlSize(.large)
    }
}

struct GameActionStatus: View {
    let title: LocalizedStringKey
    var systemImage = "hourglass"

    var body: some View {
        Label(title, systemImage: systemImage)
            .font(.subheadline)
            .foregroundStyle(GameTheme.secondaryText)
            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
    }
}

struct GameSetupForm<Content: View, Actions: View>: View {
    let docksActions: Bool
    @ViewBuilder var content: Content
    @ViewBuilder var actions: Actions

    var body: some View {
        Form {
            content
            if !docksActions {
                Section {
                    actions
                        .listRowInsets(EdgeInsets(top: 0, leading: 4, bottom: 0, trailing: 4))
                        .listRowBackground(Color.clear)
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if docksActions {
                actions
                    .frame(maxWidth: 520)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(.bar)
            }
        }
    }
}
