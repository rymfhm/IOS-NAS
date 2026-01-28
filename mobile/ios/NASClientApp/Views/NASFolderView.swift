import SwiftUI

struct NASFolderView: View {
    let folder: NASFile
    @ObservedObject var viewModel: NASClientViewModel

    var body: some View {
        List {
            ForEach(viewModel.files.filter { $0.path.hasPrefix(folder.path + "/") || $0.path == folder.path }) { file in
                NavigationLink(destination: {
                    if file.type == .folder {
                        NASFolderView(folder: file, viewModel: viewModel)
                    } else {
                        NASFileDetailView(file: file, viewModel: viewModel)
                    }
                }) {
                    NASFileRowView(file: file)
                }
            }
        }
        .navigationTitle(folder.name)
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            // Load files for this specific folder
            loadFolderContents()
        }
    }

    private func loadFolderContents() {
        // In a real implementation, you would call an API to get files for this specific folder
        // For now, we'll just reload all files and filter them in the view
        viewModel.loadFiles()
    }
}

struct NASFileDetailView: View {
    let file: NASFile
    @ObservedObject var viewModel: NASClientViewModel
    @State private var showingDownloadAction = false

    var body: some View {
        VStack(spacing: 20) {
            fileIcon
                .font(.system(size: 60))
                .padding()

            VStack(alignment: .leading, spacing: 8) {
                Text(file.name)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .lineLimit(2)

                InfoRow(title: "Size:", value: formatFileSize(file.size))
                InfoRow(title: "Type:", value: fileTypeString)
                InfoRow(title: "Modified:", value: formatDate(file.modifiedDate))
                InfoRow(title: "Location:", value: file.path)
            }
            .padding()

            Spacer()

            if file.type != .folder {
                Button(action: {
                    showingDownloadAction = true
                }) {
                    Text("Download File")
                        .font(.headline)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(10)
                }
                .padding()
                .confirmationDialog("Download Options", isPresented: $showingDownloadAction) {
                    Button("Download to Files App") {
                        downloadToFileApp()
                    }
                    Button("Save to Photos") {
                        saveToPhotos()
                    }
                    Button("Cancel", role: .cancel) { }
                }
            }
        }
        .navigationTitle(file.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var fileIcon: Image {
        switch file.type {
        case .folder:
            return Image(systemName: "folder.fill")
                .foregroundColor(.blue)
        case .image:
            return Image(systemName: "photo.fill")
                .foregroundColor(.green)
        case .video:
            return Image(systemName: "film.fill")
                .foregroundColor(.orange)
        case .audio:
            return Image(systemName: "music.note")
                .foregroundColor(.purple)
        case .document:
            return Image(systemName: "doc.fill")
                .foregroundColor(.gray)
        case .archive:
            return Image(systemName: "archivebox.fill")
                .foregroundColor(.brown)
        case .unknown:
            return Image(systemName: "questionmark.circle.fill")
                .foregroundColor(.gray)
        }
    }

    private var fileTypeString: String {
        switch file.type {
        case .folder: return "Folder"
        case .image: return "Image"
        case .video: return "Video"
        case .audio: return "Audio"
        case .document: return "Document"
        case .archive: return "Archive"
        case .unknown: return "Unknown"
        }
    }

    private func downloadToFileApp() {
        // Implementation would use UIDocumentPickerViewController or similar
        // For now, just simulate the action
        print("Downloading \(file.name) to Files app")
    }

    private func saveToPhotos() {
        // Implementation would save image/video to photo library
        // For now, just simulate the action
        print("Saving \(file.name) to Photos")
    }

    private func formatFileSize(_ size: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .long
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct InfoRow: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title)
                .fontWeight(.medium)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .foregroundColor(.primary)
        }
    }
}

struct NASFolderView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            NASFolderView(
                folder: NASFile(
                    id: "1",
                    name: "Documents",
                    size: 1024000,
                    type: .folder,
                    path: "/Documents",
                    modifiedDate: Date(),
                    thumbnailURL: nil
                ),
                viewModel: NASClientViewModel()
            )
        }
    }
}