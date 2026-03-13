import SwiftUI
import Cocoa

@MainActor
class SelectionOverlayWindow: NSPanel {
    var onSelectionComplete: (CGRect?) -> Void
    
    init(onSelectionComplete: @escaping (CGRect?) -> Void) {
        self.onSelectionComplete = onSelectionComplete
        
        let screenRect = NSScreen.main?.frame ?? .zero
        super.init(
            contentRect: screenRect,
            styleMask: [.nonactivatingPanel, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        
        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .screenSaver
        self.ignoresMouseEvents = false
        self.hasShadow = false
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        
        let contentView = SelectionOverlayView(onSelectionComplete: onSelectionComplete)
        self.contentView = NSHostingView(rootView: contentView)
    }
    
    override var canBecomeKey: Bool { return true }
    override var canBecomeMain: Bool { return true }
    
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 36 { // Enter
            onSelectionComplete(NSScreen.main?.frame)
        } else if event.keyCode == 53 { // ESC
            onSelectionComplete(nil)
        } else {
            super.keyDown(with: event)
        }
    }
}

struct SelectionOverlayView: View {
    var onSelectionComplete: (CGRect?) -> Void
    
    @State private var startPoint: CGPoint?
    @State private var currentPoint: CGPoint?
    
    var selectionRect: CGRect? {
        guard let start = startPoint, let end = currentPoint else { return nil }
        return CGRect(
            x: min(start.x, end.x),
            y: min(start.y, end.y),
            width: abs(start.x - end.x),
            height: abs(start.y - end.y)
        )
    }
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            Color.black.opacity(0.3)
                .contentShape(Rectangle())
                .edgesIgnoringSafeArea(.all)
                .overlay(
                    VStack {
                        Text("Drag to select area | ENTER = Full Screen | ESC = Cancel")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.white)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 10)
                            .background(VisualEffectView(material: .hudWindow, blendingMode: .withinWindow).cornerRadius(10))
                            .padding(.top, 100)
                        Spacer()
                    }
                )
            
            if let rect = selectionRect {
                Rectangle()
                    .fill(Color.clear)
                    .frame(width: rect.width, height: rect.height)
                    .offset(x: rect.origin.x, y: rect.origin.y)
                    .overlay(
                        Rectangle()
                            .stroke(Color.white, lineWidth: 2)
                            .frame(width: rect.width, height: rect.height)
                            .offset(x: rect.origin.x, y: rect.origin.y)
                    )
            }
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { value in
                    if startPoint == nil {
                        startPoint = value.startLocation
                    }
                    currentPoint = value.location
                }
                .onEnded { _ in
                    if let rect = selectionRect, rect.width > 10, rect.height > 10 {
                        let screenHeight = NSScreen.main?.frame.height ?? 0
                        let appKitRect = CGRect(
                            x: rect.origin.x,
                            y: screenHeight - rect.origin.y - rect.height,
                            width: rect.width,
                            height: rect.height
                        )
                        onSelectionComplete(appKitRect)
                    } else {
                        startPoint = nil
                        currentPoint = nil
                    }
                }
        )
    }
}
