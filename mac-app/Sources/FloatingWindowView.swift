import SwiftUI

struct ChatMessage: Identifiable {
    let id = UUID()
    let text: String
    let isUser: Bool
}

struct FloatingWindowView: View {
    let extractedText: String
    let initialAnswer: String
    let contextLabel: String
    let sessionId: String?
    var onDismiss: () -> Void
    
    @State private var chatHistory: [ChatMessage] = []
    @State private var userInput: String = ""
    @State private var isSending: Bool = false
    
    init(extractedText: String, answer: String, contextLabel: String, sessionId: String? = nil, onDismiss: @escaping () -> Void) {
        self.extractedText = extractedText
        self.initialAnswer = answer
        self.contextLabel = contextLabel
        self.sessionId = sessionId
        self.onDismiss = onDismiss
        print("DEBUG: FloatingWindowView initialized with sessionId: \(sessionId ?? "nil")")
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading) {
                    Text("Screen Agent")
                        .font(.headline)
                    Text(contextLabel)
                        .font(.caption2)
                        .foregroundColor(.green)
                }
                Spacer()
                Button(action: onDismiss) {
                    HStack(spacing: 4) {
                        Text("Close")
                            .font(.system(size: 12, weight: .medium))
                        Image(systemName: "xmark.circle.fill")
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.1))
                    .cornerRadius(12)
                }
                .buttonStyle(.plain)
                .onHover { inside in
                    if inside {
                        NSCursor.pointingHand.push()
                    } else {
                        NSCursor.pop()
                    }
                }
            }
            .padding()
            .background(Color.black.opacity(0.1))
            
            Divider()
            
            // Content
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        // Original Context (Collapsible maybe? Keeping it simple for now)
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Extracted Context:")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(extractedText)
                                .font(.system(size: 11, design: .monospaced))
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(Color.black.opacity(0.1))
                                .cornerRadius(4)
                        }
                        
                        // Initial Answer
                        ChatBubble(message: ChatMessage(text: initialAnswer, isUser: false))
                        
                        // Follow-up Chat History
                        ForEach(chatHistory) { msg in
                            ChatBubble(message: msg)
                                .id(msg.id)
                        }
                        
                        if isSending {
                            ProgressView()
                                .scaleEffect(0.5)
                                .frame(maxWidth: .infinity, alignment: .center)
                        }
                    }
                    .padding()
                }
                .onChange(of: chatHistory.count) { _ in
                    if let lastId = chatHistory.last?.id {
                        withAnimation {
                            proxy.scrollTo(lastId, anchor: .bottom)
                        }
                    }
                }
            }
            
            Divider()
            
            // Chat Input
            if sessionId != nil {
                HStack(spacing: 8) {
                    TextField("Ask a follow-up...", text: $userInput)
                        .textFieldStyle(.plain)
                        .padding(8)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(8)
                        .disabled(isSending)
                        .onSubmit(sendMessage)
                    
                    Button(action: sendMessage) {
                        Image(systemName: "paperplane.fill")
                            .foregroundColor(userInput.isEmpty || isSending ? .gray : .blue)
                    }
                    .buttonStyle(.plain)
                    .disabled(userInput.isEmpty || isSending)
                }
                .padding()
            } else {
                Text("Follow-up not available for this session")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding()
            }
        }
        .frame(width: 400, height: 600)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .withinWindow))
        .cornerRadius(12)
        .shadow(radius: 10)
    }
    
    private func sendMessage() {
        guard !userInput.isEmpty, let sid = sessionId else { return }
        
        let userMsg = userInput
        userInput = ""
        chatHistory.append(ChatMessage(text: userMsg, isUser: true))
        isSending = true
        
        Task {
            AgentClient.shared.sendChat(sessionId: sid, message: userMsg) { response in
                DispatchQueue.main.async {
                    isSending = false
                    if let answer = response {
                        chatHistory.append(ChatMessage(text: answer, isUser: false))
                    } else {
                        chatHistory.append(ChatMessage(text: "Error: Failed to get follow-up response.", isUser: false))
                    }
                }
            }
        }
    }
}

struct ChatBubble: View {
    let message: ChatMessage
    
    var body: some View {
        HStack {
            if message.isUser { Spacer() }
            
            Text(message.text)
                .padding(10)
                .background(message.isUser ? Color.blue.opacity(0.2) : Color.white.opacity(0.1))
                .cornerRadius(12)
                .foregroundColor(message.isUser ? .blue : .primary)
                .frame(maxWidth: 300, alignment: message.isUser ? .trailing : .leading)
            
            if !message.isUser { Spacer() }
        }
    }
}
