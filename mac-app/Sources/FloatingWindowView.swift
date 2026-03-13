import SwiftUI

struct FloatingWindowView: View {
    let extractedText: String
    let answer: String
    let contextLabel: String
    var onDismiss: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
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
            
            Divider()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Extracted Text:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(extractedText)
                        .font(.system(.body, design: .monospaced))
                        .padding(8)
                        .background(Color.black.opacity(0.1))
                        .cornerRadius(4)
                    
                    Text("Analysis:")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text(answer)
                        .font(.body)
                }
            }
        }
        .padding()
        .frame(width: 400, height: 500)
        .background(VisualEffectView(material: .hudWindow, blendingMode: .withinWindow))
        .cornerRadius(12)
        .shadow(radius: 10)
    }
}
