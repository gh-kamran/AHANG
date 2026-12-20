import SwiftUI

/// The app's own pop-up: a navy band with the crest and title, like the top of every
/// screen, over the page color, with the buttons below. Apple's alerts can't take these
/// colors. `warning` rings it in soft red for messages that mustn't be missed.
struct Popup<Buttons: View>: View {
    let title: String
    let message: String
    var warning = false
    /// Tapping outside the box closes it, as Cancel would.
    let dismiss: () -> Void
    @ViewBuilder let buttons: Buttons

    var body: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
                .onTapGesture(perform: dismiss)
            VStack(spacing: 0) {
                HStack(spacing: 10) {
                    Image(.crest)
                        .resizable()
                        .scaledToFit()
                        .frame(height: 28)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(.headline)
                        .foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 12)
                .background(Theme.navy)
                VStack(spacing: 16) {
                    Text(message)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 8) { buttons }
                }
                .padding(18)
                .background(Theme.page)
            }
            .clipShape(.rect(cornerRadius: 20))
            .frame(maxWidth: 340)
            .overlay {
                if warning {
                    RoundedRectangle(cornerRadius: 20).stroke(Theme.loss.opacity(0.7), lineWidth: 2)
                }
            }
            .shadow(color: warning ? Theme.loss.opacity(0.5) : .black.opacity(0.25), radius: 14)
            .padding(28)
            .accessibilityElement(children: .contain)
            .accessibilityAddTraits(.isModal)
        }
    }
}

extension View {
    /// Shows a `Popup` over this screen, header included, while `isPresented` is true.
    /// Every button should set `isPresented` back to false.
    func popup<Buttons: View>(
        _ title: String,
        isPresented: Binding<Bool>,
        message: String,
        warning: Bool = false,
        @ViewBuilder buttons: () -> Buttons
    ) -> some View {
        let buttons = buttons()
        return overlay {
            if isPresented.wrappedValue {
                Popup(title: title, message: message, warning: warning,
                      dismiss: { isPresented.wrappedValue = false }) { buttons }
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: isPresented.wrappedValue)
    }
}
