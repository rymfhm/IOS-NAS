import Foundation
import Combine

protocol NASClientServiceProtocol {
    func connect() -> AnyPublisher<[NASFile], Error>
    func getFiles() -> AnyPublisher<[NASFile], Error>
    func uploadFile(data: Data, filename: String) -> AnyPublisher<Bool, Error>
    func downloadFile(file: NASFile) -> AnyPublisher<Data, Error>
    func createFolder(name: String, path: String) -> AnyPublisher<Bool, Error>
    func deleteFile(path: String) -> AnyPublisher<Bool, Error>
}

class NASClientService: NASClientServiceProtocol {
    private let baseURL: String
    private let session: URLSession
    private var webSocketTask: URLSessionWebSocketTask?
    private var cancellables = Set<AnyCancellable>()

    init(baseURL: String = "http://localhost:3000") { // Use localhost for development
        self.baseURL = baseURL
        var config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        config.timeoutIntervalForResource = 300
        self.session = URLSession(configuration: config)
    }

    func connect() -> AnyPublisher<[NASFile], Error> {
        return getFiles()
    }

    func getFiles() -> AnyPublisher<[NASFile], Error> {
        guard let url = URL(string: "\(baseURL)/api/files") else {
            return Fail(error: NASClientError.invalidURL)
                .eraseToAnyPublisher()
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add authentication header if needed
        // request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        return session.dataTaskPublisher(for: request)
            .map(\.data)
            .decode(type: [NASFile].self, decoder: JSONDecoder())
            .receive(on: DispatchQueue.main)
            .mapError { error in
                if error is DecodingError {
                    return NASClientError.decodingError
                }
                return error
            }
            .eraseToAnyPublisher()
    }

    func uploadFile(data: Data, filename: String) -> AnyPublisher<Bool, Error> {
        guard let url = URL(string: "\(baseURL)/api/upload") else {
            return Fail(error: NASClientError.invalidURL)
                .eraseToAnyPublisher()
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("multipart/form-data", forHTTPHeaderField: "Content-Type")

        // Prepare multipart form data
        let boundary = UUID().uuidString
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var body = Data()
        body.append("--\(boundary)\r\n".data(using: .utf8)!)
        body.append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
        body.append("Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8)!)
        body.append(data)
        body.append("\r\n--\(boundary)--\r\n".data(using: .utf8)!)

        request.httpBody = body

        return session.dataTaskPublisher(for: request)
            .map { _ in true }
            .mapError { $0 as Error }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

    func downloadFile(file: NASFile) -> AnyPublisher<Data, Error> {
        guard let url = URL(string: "\(baseURL)/api/download/\(file.id)") else {
            return Fail(error: NASClientError.invalidURL)
                .eraseToAnyPublisher()
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        // Add authorization if needed
        // request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        return session.dataTaskPublisher(for: request)
            .map(\.data)
            .mapError { $0 as Error }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

    func createFolder(name: String, path: String) -> AnyPublisher<Bool, Error> {
        guard let url = URL(string: "\(baseURL)/api/folders") else {
            return Fail(error: NASClientError.invalidURL)
                .eraseToAnyPublisher()
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let params = ["name": name, "path": path]
        request.httpBody = try? JSONSerialization.data(withJSONObject: params)

        return session.dataTaskPublisher(for: request)
            .map { _ in true }
            .mapError { $0 as Error }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

    func deleteFile(path: String) -> AnyPublisher<Bool, Error> {
        guard let url = URL(string: "\(baseURL)/api/files/\(path.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) ?? path)") else {
            return Fail(error: NASClientError.invalidURL)
                .eraseToAnyPublisher()
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"

        return session.dataTaskPublisher(for: request)
            .map { _ in true }
            .mapError { $0 as Error }
            .receive(on: DispatchQueue.main)
            .eraseToAnyPublisher()
    }

    // WebSocket connection for real-time updates
    func connectWebSocket() {
        guard let url = URL(string: "\(baseURL)/ws") else { return }

        webSocketTask = session.webSocketTask(with: url)
        webSocketTask?.resume()
        listenToWebSocketMessages()
    }

    private func listenToWebSocketMessages() {
        webSocketTask?.receiveMessage { [weak self] result in
            switch result {
            case .success(let message):
                // Handle received message
                print("Received WebSocket message: \(message)")

                // Listen for next message
                self?.listenToWebSocketMessages()
            case .failure(let error):
                print("WebSocket error: \(error)")
            }
        }
    }
}

enum NASClientError: LocalizedError {
    case invalidURL
    case decodingError
    case networkError(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid URL"
        case .decodingError:
            return "Failed to decode response"
        case .networkError(let message):
            return message
        }
    }
}