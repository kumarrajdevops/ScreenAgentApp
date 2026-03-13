import SwiftUI
import Cocoa

@main
struct ScreenAgentApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}

@MainActor
class ResultWindow: NSPanel {
    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.nonactivatingPanel, .fullSizeContentView, .titled, .closable, .utilityWindow, .hudWindow],
            backing: .buffered,
            defer: false
        )
        self.isOpaque = false
        self.backgroundColor = .clear
        self.level = .statusBar
        self.isMovableByWindowBackground = true
        self.hasShadow = true
        self.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        self.titleVisibility = .hidden
        self.titlebarAppearsTransparent = true
    }
    
    override var canBecomeKey: Bool { return true }
    override var canBecomeMain: Bool { return true }
}

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    var statusItem: NSStatusItem?
    var floatingWindow: NSWindow?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem?.button {
            button.image = NSImage(systemSymbolName: "eye", accessibilityDescription: "Screen Agent")
        }
        
        setupMenu()
        setupHotkey()
    }
    
    func setupMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Analyze Screen (⌘⇧<)", action: #selector(triggerAnalysis), keyEquivalent: "<"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Quit", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
        statusItem?.menu = menu
    }
    
    func setupHotkey() {
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.modifierFlags.contains([.command, .shift]), event.charactersIgnoringModifiers == "<" {
                self.triggerAnalysis()
                return nil
            }
            return event
        }
        
        NSEvent.addGlobalMonitorForEvents(matching: .keyDown) { event in
             if event.modifierFlags.contains([.command, .shift]), event.charactersIgnoringModifiers == "<" {
                Task { @MainActor in
                    self.triggerAnalysis()
                }
            }
        }
    }
    
    private var selectionWindow: SelectionOverlayWindow?
    
    @objc func triggerAnalysis() {
        if selectionWindow != nil { return }
        
        selectionWindow = SelectionOverlayWindow { rect in
            self.selectionWindow?.orderOut(self)
            self.selectionWindow = nil
            
            if let capturedRect = rect {
                let screenRect = NSScreen.main?.frame ?? .zero
                let isFullScreen = abs(capturedRect.width - screenRect.width) < 10 && abs(capturedRect.height - screenRect.height) < 10
                let contextLabel = isFullScreen ? "✔ Full Screen" : "✔ Region Selected"
                
                guard let image = CaptureManager.captureScreen(rect: capturedRect) else { return }
                
                AgentClient.shared.sendToAgent(image: image) { text, answer, sessionId in
                    DispatchQueue.main.async {
                        self.showResult(text: text ?? "Error", answer: answer ?? "Failed to get response", contextLabel: contextLabel, sessionId: sessionId)
                    }
                }
            }
        }
        
        selectionWindow?.makeKeyAndOrderFront(self)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func showResult(text: String, answer: String, contextLabel: String, sessionId: String?) {
        if floatingWindow == nil {
            let window = ResultWindow(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 600)
            )
            window.center()
            floatingWindow = window
        }
        
        let contentView = FloatingWindowView(extractedText: text, answer: answer, contextLabel: contextLabel, sessionId: sessionId) {
            self.floatingWindow?.orderOut(self)
            self.floatingWindow = nil // Clear so it can be recreated properly
        }
        
        floatingWindow?.contentView = NSHostingView(rootView: contentView)
        
        // Add Esc key support
        NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if event.keyCode == 53 { // ESC
                self.floatingWindow?.orderOut(self)
                return nil
            }
            return event
        }
        
        floatingWindow?.makeKeyAndOrderFront(self)
    }
}
