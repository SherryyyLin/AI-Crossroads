import SwiftUI
#if os(iOS)
import UIKit
#elseif os(macOS)
import AppKit
#endif

struct BoardArtwork: View {
    let name: String

    var body: some View {
        if let picture { picture.resizable() }
        else { Rectangle().fill(.secondary.opacity(0.15)) }
    }

    private var picture: Image? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "jpg") else { return nil }
        #if os(iOS)
        return UIImage(contentsOfFile: url.path).map(Image.init(uiImage:))
        #elseif os(macOS)
        return NSImage(contentsOf: url).map(Image.init(nsImage:))
        #else
        return nil
        #endif
    }
}
