import SwiftUI

struct ActionCard: View {
    let title: String
    let description: String
    let buttonTitle: String
    let icon: String
    let tint: Color
    let action: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Image(systemName: icon)
                .font(.title2.weight(.semibold))
                .foregroundStyle(tint)
            Text(title)
                .font(.title3.weight(.semibold))
            Text(description)
                .foregroundStyle(.secondary)
            Spacer(minLength: 0)
            Button(buttonTitle, action: action)
                .buttonStyle(.borderedProminent)
                .tint(tint)
        }
        .frame(maxWidth: .infinity, minHeight: 180, alignment: .leading)
        .padding(20)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
    }
}
