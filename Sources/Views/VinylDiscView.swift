import SwiftUI

struct VinylDiscView: View {
    let track: Track?
    let size: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        gradient: Gradient(colors: [
                            Color(white: 0.26),
                            Color(white: 0.045),
                            Color.black,
                            Color(white: 0.16)
                        ]),
                        center: .center,
                        startRadius: size * 0.08,
                        endRadius: size * 0.5
                    )
                )

            ForEach(0..<42, id: \.self) { index in
                Circle()
                    .stroke(Color.white.opacity(index % 3 == 0 ? 0.12 : 0.055), lineWidth: 0.55)
                    .scaleEffect(CGFloat(16 + index) / 56)
            }

            Circle()
                .fill(AngularGradient(
                    gradient: Gradient(colors: [
                        Color.white.opacity(0.01),
                        Color.white.opacity(0.18),
                        Color.white.opacity(0.01),
                        Color.white.opacity(0.08),
                        Color.white.opacity(0.01)
                    ]),
                    center: .center,
                    angle: .degrees(22)
                ))
                .blendMode(.screen)
                .opacity(0.7)

            ArtworkView(track: track, cornerRadius: 0)
                .frame(width: size * 0.36, height: size * 0.36)
                .clipShape(Circle())
                .overlay(Circle().stroke(Color.white.opacity(0.22), lineWidth: 1.2))

            Circle()
                .fill(Color.black)
                .frame(width: size * 0.018, height: size * 0.018)
                .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 0.7))
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.75), radius: 26, x: 0, y: 18)
    }
}
