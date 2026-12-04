import SwiftUI

struct OnboardingView: View {
    @EnvironmentObject private var model: AppModel
    @State private var working = false

    var body: some View {
        VStack(spacing: 28) {
            Spacer()
            Image(systemName: "lock.open.fill")
                .font(.system(size: 64, weight: .semibold))
                .foregroundStyle(.tint)
            VStack(spacing: 12) {
                Text("Puzzles first. Scrolling later.")
                    .font(.largeTitle.bold())
                    .multilineTextAlignment(.center)
                Text("You pick the apps you lose time to. Unlockle keeps them shut until you've done your daily puzzles. To do that, it needs Screen Time access. It never sees what you do in those apps, and nothing leaves your phone.")
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal)

            if let error = model.authError {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.red)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
            }
            Spacer()

            Button {
                working = true
                Task {
                    await model.requestAuthorization()
                    working = false
                }
            } label: {
                Text(working ? "Asking..." : "Allow Screen Time access")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(working)

            #if targetEnvironment(simulator)
            Button("Skip (Screen Time doesn't work in the Simulator)") {
                model.finishOnboarding()
            }
            .font(.footnote)
            #endif
        }
        .padding(24)
    }
}
