import Foundation
import AVFoundation
import UIKit

struct TrackMetadata {
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var artworkData: Data?
}

enum MetadataReader {
    static func read(url: URL, fallbackTitle: String) async -> TrackMetadata {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let asset = AVAsset(url: url)
                var title = fallbackTitle
                var artist = "未知歌手"
                var album = "未知专辑"
                var artworkData: Data?

                for item in asset.commonMetadata {
                    guard let key = item.commonKey else { continue }
                    switch key {
                    case .commonKeyTitle:
                        title = item.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? title
                    case .commonKeyArtist:
                        artist = item.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? artist
                    case .commonKeyAlbumName:
                        album = item.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines) ?? album
                    case .commonKeyArtwork:
                        artworkData = item.dataValue
                    default:
                        break
                    }
                }

                let seconds = CMTimeGetSeconds(asset.duration)
                let duration = seconds.isFinite && seconds > 0 ? seconds : 0
                let optimizedArtwork = MetadataReader.resizeArtwork(artworkData)
                continuation.resume(returning: TrackMetadata(
                    title: title.isEmpty ? fallbackTitle : title,
                    artist: artist.isEmpty ? "未知歌手" : artist,
                    album: album.isEmpty ? "未知专辑" : album,
                    duration: duration,
                    artworkData: optimizedArtwork
                ))
            }
        }
    }

    private static func resizeArtwork(_ data: Data?) -> Data? {
        guard let data, let image = UIImage(data: data) else { return data }
        let maxSide: CGFloat = 600
        let largestSide = max(image.size.width, image.size.height)
        guard largestSide > maxSide else { return image.jpegData(compressionQuality: 0.78) ?? data }
        let scale = maxSide / largestSide
        let targetSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let renderer = UIGraphicsImageRenderer(size: targetSize)
        let resized = renderer.image { _ in image.draw(in: CGRect(origin: .zero, size: targetSize)) }
        return resized.jpegData(compressionQuality: 0.78) ?? data
    }
}
