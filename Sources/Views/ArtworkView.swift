import SwiftUI

struct ArtworkView: View {
    let track: Track?
    let cornerRadius: CGFloat

    init(track: Track?, cornerRadius: CGFloat = 6) {
        self.track = track
        self.cornerRadius = cornerRadius
    }

    var body: some View {
        ZStack {
            if let image = track?.artwork {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    LinearGradient(
                        colors: [
                            Color(hue: track?.hue ?? 0.98, saturation: 0.68, brightness: 0.72),
                            Color(hue: track?.hue ?? 0.98, saturation: 0.55, brightness: 0.20)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    if let title = track?.title {
                        Text(String(title.prefix(2)))
                            .font(.system(size: 38, weight: .heavy, design: .rounded))
                            .opacity(0.72)
                    } else {
                        Image(systemName: "music.note")
                            .font(.system(size: 38, weight: .light))
                            .opacity(0.6)
                    }
                }
            }
        }
        .clipped()
        .cornerRadius(cornerRadius)
    }
}
