import Foundation
import Combine

class NASClientViewModel: ObservableObject {
    @Published var files: [NASFile] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private var cancellables = Set<AnyCancellable>()
    private let nasService: NASClientService

    init(service: NASClientService = NASClientService()) {
        self.nasService = service
    }

    func connectToNAS() {
        isLoading = true
        errorMessage = nil

        nasService.connect()
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] files in
                    self?.files = files
                }
            )
            .store(in: &cancellables)
    }

    func loadFiles() {
        isLoading = true
        errorMessage = nil

        nasService.getFiles()
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] files in
                    self?.files = files
                }
            )
            .store(in: &cancellables)
    }

    func uploadFile(data: Data, filename: String) {
        isLoading = true
        errorMessage = nil

        nasService.uploadFile(data: data, filename: filename)
            .sink(
                receiveCompletion: { [weak self] completion in
                    self?.isLoading = false
                    if case .failure(let error) = completion {
                        self?.errorMessage = error.localizedDescription
                    }
                },
                receiveValue: { [weak self] _ in
                    self?.loadFiles() // Refresh file list after upload
                }
            )
            .store(in: &cancellables)
    }

    func downloadFile(file: NASFile) -> AnyPublisher<Data, Error> {
        return nasService.downloadFile(file: file)
    }
}

// MARK: - Models
struct NASFile: Identifiable, Codable {
    let id: String
    let name: String
    let size: Int64
    let type: FileType
    let path: String
    let modifiedDate: Date
    let thumbnailURL: String?

    enum FileType: String, Codable {
        case folder, document, image, video, audio, archive, unknown
    }
}