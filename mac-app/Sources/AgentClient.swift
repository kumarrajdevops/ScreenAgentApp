import Foundation
import Cocoa

@MainActor
class AgentClient {
    static let shared = AgentClient()
    private let serverURL = URL(string: "http://127.0.0.1:8000/analyze")!
    private let textURL = URL(string: "http://127.0.0.1:8000/analyze-text")!

    func sendToAgent(image: NSImage, completion: @escaping @Sendable (String?, String?) -> Void) {
        guard let imageData = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: imageData),
              let pngData = bitmap.representation(using: .png, properties: [:]) else {
            completion(nil, nil)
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

        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data, error == nil else {
                completion(nil, nil)
                return
            }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let text = json["text"] as? String,
               let answer = json["answer"] as? String {
                completion(text, answer)
            } else {
                completion(nil, nil)
            }
        }.resume()
    }
    
    func sendTextToAgent(text: String, completion: @escaping @Sendable (String?, String?) -> Void) {
        var request = URLRequest(url: textURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        let json: [String: Any] = ["text": text, "answer": ""]
        request.httpBody = try? JSONSerialization.data(withJSONObject: json)
        
        URLSession.shared.dataTask(with: request) { data, response, error in
            guard let data = data, error == nil else {
                completion(nil, nil)
                return
            }
            if let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
               let text = json["text"] as? String,
               let answer = json["answer"] as? String {
                completion(text, answer)
            } else {
                completion(nil, nil)
            }
        }.resume()
    }
}
