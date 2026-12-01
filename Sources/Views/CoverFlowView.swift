import SwiftUI

struct CoverFlowView: View {
    @EnvironmentObject private var store: LibraryStore
    @Binding var isPresented: Bool
    let onImport: () -> Void

    @State private var selectedIndex = 0
    @State private var dragOffset: CGFloat = 0
    @State private var isDragging = false

    var body: some View {
        GeometryReader { geometry in
            let isLandscape = geometry.size.width > geometry.size.height
            let coverSize = min(geometry.size.width * (isLandscape ? 0.30 : 0.57),
                                geometry.size.height * (isLandscape ? 0.44 : 0.41),
                                310)

            ZStack {
                LinearGradient(
                    colors: [Color(white: 0.11), Color.black],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()

                RadialGradient(
                    gradient: Gradient(colors: [
                        Color(hue: selectedTrack?.hue ?? 0.98, saturation: 0.62, brightness: 0.50).opacity(0.20),
                        Color.clear
                    ]),
                    center: .center,
                    startRadius: 20,
                    endRadius: max(geometry.size.width, geometry.size.height) * 0.62
                )
                .ignoresSafeArea()

                if isLandscape {
                    HStack(spacing: 0) {
                        VStack(spacing: 0) {
                            header
                            coverStage(size: coverSize)
                        }
                        .frame(width: geometry.size.width * 0.70)
                        detailPanel(size: coverSize)
                            .frame(width: geometry.size.width * 0.30)
                    }
                } else {
                    VStack(spacing: 0) {
                        header
                        Spacer(minLength: 0)
                        coverStage(size: coverSize)
                        Spacer(minLength: 0)
                        detailPanel(size: coverSize)
                    }
                }
            }
        }
        .onAppear { selectedIndex = store.currentIndex }
    }

    private var selectedTrack: Track? {
        guard store.tracks.indices.contains(selectedIndex) else { return nil }
        return store.tracks[selectedIndex]
    }

    private var header: some View {
        HStack {
            Button {
                isPresented = false
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.09))
                    .clipShape(Circle())
            }
            Spacer()
            Text("COVER FLOW · 选歌")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(.white.opacity(0.48))
                .kerning(1.8)
            Spacer()
            Button(action: onImport) {
                Image(systemName: "plus")
                    .font(.system(size: 15, weight: .semibold))
                    .frame(width: 34, height: 34)
                    .background(.white.opacity(0.09))
                    .clipShape(Circle())
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 22)
        .padding(.top, 8)
    }

    private func coverStage(size: CGFloat) -> some View {
        ZStack {
            if store.hasTracks {
                ForEach(store.tracks.indices, id: \.self) { index in
                    let offset = index - selectedIndex
                    if abs(offset) <= 3 {
                        CoverFlowCell(track: store.tracks[index], size: size)
                            .frame(width: size, height: size * 1.35)
                            .offset(x: CGFloat(offset) * size * 0.64 + dragOffset,
                                    y: -size * 0.12)
                            .scaleEffect(1 - CGFloat(abs(offset)) * 0.035)
                            .rotation3DEffect(
                                .degrees(Double(offset) * -57),
                                axis: (x: 0, y: 1, z: 0),
                                perspective: 0.62
                            )
                            .opacity(1 - Double(abs(offset)) * 0.17)
                            .brightness(-Double(abs(offset)) * 0.10)
                            .zIndex(Double(20 - abs(offset)))
                            .onTapGesture {
                                if offset == 0 {
                                    store.selectTrack(at: index, autoplay: true)
                                    isPresented = false
                                } else {
                                    selectedIndex = index
                                }
                            }
                    }
                }
            } else {
                VStack(spacing: 12) {
                    RoundedRectangle(cornerRadius: 8)
                        .fill(.white.opacity(0.07))
                        .frame(width: size, height: size)
                        .overlay(Image(systemName: "music.note").font(.system(size: 36)).opacity(0.45))
                    Text("导入本地歌曲后，在这里滑动选歌")
                        .font(.system(size: 12))
                        .foregroundColor(.white.opacity(0.42))
                }
            }
        }
        .frame(maxWidth: .infinity, minHeight: size * 1.45)
        .gesture(
            DragGesture(minimumDistance: 25)
                .onChanged { value in
                    isDragging = true
                    dragOffset = value.translation.width * 0.55
                }
                .onEnded { value in
                    isDragging = false
                    guard store.hasTracks else { return }
                    let step = Int((-value.translation.width / (size * 0.55)).rounded())
                    let proposed = selectedIndex + step
                    selectedIndex = min(max(proposed, 0), store.tracks.count - 1)
                    withAnimation(.spring(response: 0.32, dampingFraction: 0.82)) {
                        dragOffset = 0
                    }
                }
        )
        .animation(isDragging ? nil : .spring(response: 0.38, dampingFraction: 0.82), value: selectedIndex)
    }

    private func detailPanel(size: CGFloat) -> some View {
        VStack(spacing: 7) {
            Text(selectedTrack?.title ?? "未选择歌曲")
                .font(.system(size: 20, weight: .bold))
                .lineLimit(1)
            Text(selectedTrack?.artist ?? "")
                .font(.system(size: 12))
                .foregroundColor(.white.opacity(0.48))
                .lineLimit(1)
            Text(selectedTrack?.album ?? "")
                .font(.system(size: 10))
                .foregroundColor(.white.opacity(0.28))
                .lineLimit(1)

            Button {
                guard let selectedTrack else { return }
                if let index = store.tracks.firstIndex(where: { $0.id == selectedTrack.id }) {
                    store.selectTrack(at: index, autoplay: true)
                    isPresented = false
                }
            } label: {
                Text("播放这张专辑")
                    .font(.system(size: 12, weight: .semibold))
                    .padding(.horizontal, 24)
                    .padding(.vertical, 9)
                    .background(store.hasTracks ? Color.white : Color.white.opacity(0.18))
                    .foregroundColor(store.hasTracks ? .black : .white.opacity(0.55))
                    .clipShape(Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!store.hasTracks)
            .padding(.top, 4)

            if store.hasTracks {
                Text(String(format: "%02d / %02d", selectedIndex + 1, store.tracks.count))
                    .font(.system(size: 10))
                    .foregroundColor(.white.opacity(0.35))
                    .padding(.top, 2)
            }
        }
        .padding(.bottom, 18)
    }
}

private struct CoverFlowCell: View {
    let track: Track
    let size: CGFloat

    var body: some View {
        VStack(spacing: 3) {
            ArtworkView(track: track, cornerRadius: 4)
                .frame(width: size, height: size)
                .overlay(
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(.white.opacity(0.12), lineWidth: 1)
                )
                .shadow(color: .black.opacity(0.7), radius: 16, x: 0, y: 10)

            ArtworkView(track: track, cornerRadius: 4)
                .frame(width: size, height: size * 0.32)
                .scaleEffect(y: -1)
                .opacity(0.28)
                .mask(
                    LinearGradient(
                        colors: [.clear, .black],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
        }
    }
}
