import Foundation
import UIKit

struct Track: Identifiable, Codable, Equatable {
    let id: UUID
    let fileName: String
    var title: String
    var artist: String
    var album: String
    var duration: TimeInterval
    var artworkData: Data?
    var dateAdded: Date

    init(
        id: UUID = UUID(),
        fileName: String,
        title: String,
        artist: String = "未知歌手",
        album: String = "未知专辑",
        duration: TimeInterval = 0,
        artworkData: Data? = nil,
        dateAdded: Date = Date()
    ) {
        self.id = id
        self.fileName = fileName
        self.title = title
        self.artist = artist
        self.album = album
        self.duration = duration
        self.artworkData = artworkData
        self.dateAdded = dateAdded
    }

    var artwork: UIImage? {
        guard let artworkData else { return nil }
        return UIImage(data: artworkData)
    }

    var hue: Double {
        let value = title.unicodeScalars.reduce(0) { ($0 &+ Int($1.value)) % 360 }
        return Double(value) / 360.0
    }
}
