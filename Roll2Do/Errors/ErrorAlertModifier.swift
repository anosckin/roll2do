import SwiftUI

struct ErrorAlertModifier: ViewModifier {
    @Binding var error: UserFacingError?

    func body(content: Content) -> some View {
        content.alert(
            error?.title ?? "",
            isPresented: Binding(
                get: { error != nil },
                set: { isPresented in
                    if !isPresented { error = nil }
                }
            ),
            presenting: error
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { error in
            Text(error.message)
        }
    }
}

extension View {
    /// For an action that failed while the screen itself is still usable.
    func errorAlert(_ error: Binding<UserFacingError?>) -> some View {
        modifier(ErrorAlertModifier(error: error))
    }
}
