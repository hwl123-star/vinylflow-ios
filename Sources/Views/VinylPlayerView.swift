import SwiftUI

private func formattedTime(_ time: TimeInterval) -> String {
    guard time.isFinite, time > 0 else { return "00:00" }
    let total = Int(time)
    return String(format: "%02d:%02d", total / 60, total % 60)
}

struct VinylPlayerView: View {
    @EnvironmentObject private var store: LibraryStore
    @Binding var showPicker: Bool
    let onImport: () -> Void

    @State private var angle: Double = 0

    private let spinTimer = Timer.publish(every: 1.0 / 30, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height
            let discSize = min(geometry.size.width * (isLandscape ? 0.48 : 0.79),
                               geometry.size.height * (isLandscape ? 0.72 : 0.43),
                               390)

            ZStack {
                LinearGradient(
                    colors: [Color(white: 0.10), Color.black],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()

                RadialGradient(
                    gradient: Gradient(colors: [
                        Color(hue: store.currentTrack?.hue ?? 0.98, saturation: 0.6, brightness: 0.45).opacity(0.22),
                        Color.clear
                    ]),
                    center: .center,
                    startRadius: 10,
                    endRadius: max(geometry.size.width, geometry.size.height) * 0.65
                )
                .ignoresSafeArea()

                if isLandscape {
                    HStack(spacing: 18) {
                        turntable(size: discSize)
                        infoPanel
                            .frame(width: geometry.size.width * 0.34)
                    }
                    .padding(.horizontal, 24)
                } else {
                    VStack(spacing: 0) {
                        header
                        Spacer(minLength: 4)
                        turntable(size: discSize)
                        Spacer(minLength: 8)
                        infoPanel
                        Spacer(minLength: 14)
                    }
                    .padding(.horizontal, 22)
                }
            }
        }
        .onReceive(spinTimer) { _ in
            if store.isPlaying {
                angle = (angle + 3.2).truncatingRemainder(dividingBy: 360)
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("VINYL FLOW")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundColor(.white.opacity(0.45))
                    .kerning(2.2)
                Text("本地黑胶播放器")
                    .font(.system(size: 17, weight: .bold))
            }
            Spacer()
            Button {
                showPicker = true
            } label: {
                Label("选歌", systemImage: "square.stack.3d.up")
                    .font(.system(size: 13, weight: .semibold))
                    .padding(.horizontal, 13)
                    .padding(.vertical, 8)
                    .background(.white.opacity(0.10))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!store.hasTracks)
            .opacity(store.hasTracks ? 1 : 0.4)
        }
        .padding(.top, 8)
    }

    private func turntable(size: CGFloat) -> some View {
        ZStack {
            Circle()
                .fill(Color.black.opacity(0.45))
                .frame(width: size * 1.06, height: size * 1.06)
                .blur(radius: 18)

            Circle()
                .fill(Color(white: 0.12))
                .frame(width: size, height: size)
                .offset(x: -size * 0.045, y: size * 0.018)
                .opacity(0.42)

            Circle()
                .fill(Color(white: 0.16))
                .frame(width: size, height: size)
                .offset(x: size * 0.04, y: size * 0.012)
                .opacity(0.52)

            VinylDiscView(track: store.currentTrack, size: size)
                .rotationEffect(.degrees(angle))
                .onTapGesture { store.togglePlay() }

            TonearmView(size: size)
                .rotationEffect(.degrees(store.isPlaying ? -2 : -30), anchor: .topTrailing)
                .animation(.easeInOut(duration: 0.7), value: store.isPlaying)
        }
        .frame(width: size * 1.18, height: size * 1.08)
        .gesture(
            DragGesture(minimumDistance: 32)
                .onEnded { value in
                    if value.translation.width < -42 {
                        store.next()
                    } else if value.translation.width > 42 {
                        store.previous()
                    }
                }
        )
    }

    private var infoPanel: some View {
        VStack(spacing: 8) {
            Text(store.currentTrack?.title ?? "还没有歌曲")
                .font(.system(size: 22, weight: .bold))
                .lineLimit(1)
            Text(store.currentTrack?.artist ?? "点导入音乐开始")
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.46))
                .lineLimit(1)

            VStack(spacing: 5) {
                Slider(
                    value: Binding(
                        get: { store.currentTime },
                        set: { store.seek(to: $0) }
                    ),
                    in: 0...max(store.duration, 1)
                )
                .accentColor(.white)
                .disabled(!store.hasTracks)
                HStack {
                    Text(formattedTime(store.currentTime))
                    Spacer()
                    Text(formattedTime(store.duration))
                }
                .font(.system(size: 9))
                .foregroundColor(.white.opacity(0.32))
            }
            .padding(.top, 4)

            HStack(spacing: 32) {
                Button { store.previous() } label: {
                    Image(systemName: "backward.end.fill")
                        .font(.system(size: 20))
                }
                Button { store.togglePlay() } label: {
                    Image(systemName: store.isPlaying ? "pause.fill" : "play.fill")
                        .font(.system(size: 21, weight: .bold))
                        .foregroundColor(.black)
                        .frame(width: 47, height: 47)
                        .background(Color.white)
                        .clipShape(Circle())
                }
                Button { store.next() } label: {
                    Image(systemName: "forward.end.fill")
                        .font(.system(size: 20))
                }
            }
            .buttonStyle(.plain)
            .foregroundColor(.white.opacity(0.82))
            .disabled(!store.hasTracks)

            if !store.hasTracks {
                Button(action: onImport) {
                    Text("导入音乐")
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                        .background(Color.white)
                        .foregroundColor(.black)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Text("左右滑动切歌 · 点唱片播放/暂停")
                    .font(.system(size: 9))
                    .foregroundColor(.white.opacity(0.25))
            }
        }
    }
}

private struct TonearmView: View {
    let size: CGFloat

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Circle()
                .fill(LinearGradient(colors: [.white, .gray], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: size * 0.10, height: size * 0.10)
                .offset(x: -size * 0.03, y: size * 0.01)
            RoundedRectangle(cornerRadius: 4)
                .fill(LinearGradient(colors: [Color(white: 0.35), Color(white: 0.95), Color(white: 0.35)], startPoint: .leading, endPoint: .trailing))
                .frame(width: size * 0.035, height: size * 0.48)
                .offset(x: -size * 0.10, y: size * 0.08)
                .rotationEffect(.degrees(10), anchor: .top)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color(white: 0.75))
                .frame(width: size * 0.14, height: size * 0.045)
                .offset(x: -size * 0.20, y: size * 0.52)
                .rotationEffect(.degrees(-8))
        }
        .frame(width: size * 0.32, height: size * 0.70)
        .offset(x: size * 0.42, y: -size * 0.44)
        .shadow(color: .black.opacity(0.8), radius: 5, x: 2, y: 4)
    }
}
