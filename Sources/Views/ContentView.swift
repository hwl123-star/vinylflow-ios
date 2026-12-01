import SwiftUI
import UniformTypeIdentifiers

struct ContentView: View {
    @EnvironmentObject private var store: LibraryStore
    @State private var showPicker = false
    @State private var showImporter = false

    var body: some View {
        ZStack {
            VinylPlayerView(showPicker: $showPicker) {
                showImporter = true
            }

            if showPicker {
                CoverFlowView(isPresented: $showPicker) {
                    showImporter = true
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
                .zIndex(10)
            }
        }
        .fileImporter(
            isPresented: $showImporter,
            allowedContentTypes: [UTType.audio],
            allowsMultipleSelection: true
        ) { result in
            switch result {
            case .success(let urls):
                Task { await store.importFiles(urls) }
            case .failure(let error):
                store.errorMessage = "选择文件失败：\(error.localizedDescription)"
            }
        }
        .alert(
            "提示",
            isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button("好", role: .cancel) { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "")
        }
        .animation(.easeInOut(duration: 0.28), value: showPicker)
        .preferredColorScheme(.dark)
        .statusBar(hidden: true)
    }
}
