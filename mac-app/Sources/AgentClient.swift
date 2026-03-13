import Foundation
import Cocoa

@MainActor
class AgentClient {
    static let shared = AgentClient()
    private let serverURL = URL(string: "http://127.0.0.1:8000/analyze")!
    private let chatURL = URL(string: "http://127.0.0.1:8000/chat")!
    private let textURL = URL(string: "http://127.0.0.1:8000/analyze-text")!

    func sendToAgent(image: NSImage, completion: @escaping @Sendable (String?, String?, String?) -> Void) {
        guard let imageData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: imageData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            completion(nil, "Image Conversion Error", nil)
            return
        }

        var request = URLRequest(url: serverURL)
        request.httpMethod = "POST"
        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"screen.png\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: image/png\r\n\r\n".data(using: .utf8)!)
        body.append(pngData)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            Task { @MainActor in
                self?.handleResponse(data: data, error: error, completion: completion)
            }
        }.resume()
    }
    
    func sendTextToAgent(text: String, completion: @escaping @Sendable (String?, String?, String?) -> Void) {
        var request = URLRequest(url: textURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let json: [String: Any] = ["text": text, "answer": ""]
        request.httpBody = try? JSONSerialization.data(withJSONObject: json)
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            Task { @MainActor in
                self?.handleResponse(data: data, error: error, completion: completion)
            }
        }.resume()
    }
    
    private func handleResponse(data: Data?, error: Error?, completion: @escaping @Sendable (String?, String?, String?) -> Void) {
        guard let data = data, error == nil else {
            completion(nil, "Network Error: \(error?.localizedDescription ?? "Unknown")", nil)
            return
        }
        
        if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
            if let text = json["text"] as? String,
               let answer = json["answer"] as? String {
                let sessionId = json["session_id"] as? String
                completion(text, answer, sessionId)
            } else if let detail = json["detail"] as? String {
                // FastAPI error details (like Quota Exceeded)
                completion("Backend Error", detail, nil)
            } else {
                completion(nil, "Invalid Server Response", nil)
            }
        } else {
            let rawString = String(data: data, encoding: .utf8) ?? "Unreadable Response"
            completion(nil, "Parse Error: \(rawString)", nil)
        }
    }

    func sendChat(sessionId: String, message: String, completion: @escaping @Sendable (String?) -> Void) {
        var request = URLRequest(url: chatURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let json: [String: Any] = ["session_id": sessionId, "message": message]
        request.httpBody = try? JSONSerialization.data(withJSONObject: json)
        
        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let data = data, error == nil else {
                completion("Network Error")
                return
            }
            
            Task { @MainActor in
                if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
                    if let answer = json["answer"] as? String {
                        completion(answer)
                    } else if let detail = json["detail"] as? String {
                        completion("Error: \(detail)")
                    } else {
                        completion("Error: Invalid Response")
                    }
                } else {
                    completion("Error: Parse Failed")
                }
            }
        }.resume()
    }
}
