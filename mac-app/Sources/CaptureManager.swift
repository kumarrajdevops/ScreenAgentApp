import Cocoa

class CaptureManager {
    static func captureScreen(rect: CGRect? = nil) -> NSImage? {
        let captureRect: CGRect = rect ?? (NSScreen.main?.frame ?? .zero)
        
        guard let image = CGWindowListCreateImage(captureRect, .optionOnScreenOnly, kCGNullWindowID, .bestResolution) else {
            return nil
        }
        
        return NSImage(cgImage: image, size: captureRect.size)
    }
}
