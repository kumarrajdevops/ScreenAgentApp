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
                
                AgentClient.shared.sendToAgent(image: image) { text, answer in
                    DispatchQueue.main.async {
                        self.showResult(text: text ?? "Error", answer: answer ?? "Failed to get response", contextLabel: contextLabel)
                    }
                }
            }
        }
        
        selectionWindow?.makeKeyAndOrderFront(self)
        NSApp.activate(ignoringOtherApps: true)
    }
    
    func showResult(text: String, answer: String, contextLabel: String) {
        if floatingWindow == nil {
            let window = NSWindow(
                contentRect: NSRect(x: 0, y: 0, width: 400, height: 500),
                styleMask: [.borderless, .fullSizeContentView],
                backing: .buffered, defer: false)
            window.isOpaque = false
            window.backgroundColor = .clear
            window.level = .statusBar
            window.center()
            floatingWindow = window
        }
        
        let contentView = FloatingWindowView(extractedText: text, answer: answer, contextLabel: contextLabel) {
            self.floatingWindow?.orderOut(self)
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
