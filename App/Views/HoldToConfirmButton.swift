import SwiftUI

/// You have to keep your finger down for the full duration. Let go early and
/// it resets. That pause is the point.
struct HoldToConfirmButton: View {
    let title: String
    let duration: Double
    let isEnabled: Bool
    let action: () -> Void

    @State private var progress: Double = 0
    @State private var isHolding = false

    var body: some View {
        ZStack(alignment: .leading) {
            GeometryReader { geo in
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.red.opacity(0.18))
                    .frame(width: geo.size.width * progress)
            }
            HStack {
                Image(systemName: isHolding ? "hand.raised.fill" : "exclamationmark.lock.fill")
                Text(isHolding ? "Keep holding..." : title)
                    .fontWeight(.semibold)
                Spacer()
            }
            .padding(.horizontal)
            .foregroundStyle(isEnabled ? Color.red : .secondary)
        }
        .frame(height: 50)
        .contentShape(Rectangle())
        .onLongPressGesture(minimumDuration: duration, maximumDistance: 40) {
            isHolding = false
            withAnimation(.easeOut(duration: 0.2)) { progress = 0 }
            action()
        } onPressingChanged: { pressing in
            guard isEnabled else { return }
            isHolding = pressing
            if pressing {
                withAnimation(.linear(duration: duration)) { progress = 1 }
            } else {
                withAnimation(.easeOut(duration: 0.2)) { progress = 0 }
            }
        }
        .disabled(!isEnabled)
        .opacity(isEnabled ? 1 : 0.5)
        .accessibilityLabel(title)
        .accessibilityHint("Press and hold for \(Int(duration)) seconds.")
        .listRowInsets(EdgeInsets())
    }
}
