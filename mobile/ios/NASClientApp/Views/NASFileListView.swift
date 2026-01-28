import SwiftUI

struct NASFileListView: View {
    @ObservedObject var viewModel: NASClientViewModel

    var body: some View {
        Group {
            if viewModel.isLoading {
                ProgressView("Loading files...")
            } else if let errorMessage = viewModel.errorMessage {
                VStack {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.largeTitle)
                        .foregroundColor(.red)

                    Text("Error")
                        .font(.headline)

                    Text(errorMessage)
                        .font(.caption)
                        .multilineTextAlignment(.center)
                        .padding()

                    Button("Retry") {
                        viewModel.loadFiles()
                    }
                    .padding()
                }
            } else {
                fileListView
            }
        }
        .alert("Error", isPresented: Binding<Bool>(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("OK") { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }

    private var fileListView: some View {
        List {
            ForEach(viewModel.files) { file in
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
        .refreshable {
            viewModel.loadFiles()
        }
        .toolbar {
            ToolbarItemGroup(placement: .navigationBarTrailing) {
                Button(action: {
                    // Add new folder action
                    createNewFolder()
                }) {
                    Image(systemName: "folder.badge.plus")
                }

                Button(action: {
                    // Upload action
                    // This would typically trigger a file picker
                }) {
                    Image(systemName: "square.and.arrow.up")
                }
            }
        }
    }

    private func createNewFolder() {
        // Show alert to get folder name
        // This would be implemented with a custom alert since SwiftUI alerts don't support text fields
        // For now, we'll just call the service directly with a placeholder name
        viewModel.nasService.createFolder(name: "New Folder", path: "/")
            .sink(
                receiveCompletion: { completion in
                    if case .failure(let error) = completion {
                        print("Error creating folder: \(error)")
                    }
                },
                receiveValue: { success in
                    if success {
                        viewModel.loadFiles()
                    }
                }
            )
            .store(in: &viewModel.cancellables)
    }
}

struct NASFileRowView: View {
    let file: NASFile

    var body: some View {
        HStack {
            fileIcon
            VStack(alignment: .leading) {
                Text(file.name)
                    .font(.body)
                    .lineLimit(1)

                Text(formatFileSize(file.size))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(formatDate(file.modifiedDate))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }

    private var fileIcon: some View {
        Group {
            switch file.type {
            case .folder:
                Image(systemName: "folder.fill")
                    .foregroundColor(.blue)
            case .image:
                Image(systemName: "photo.fill")
                    .foregroundColor(.green)
            case .video:
                Image(systemName: "film.fill")
                    .foregroundColor(.orange)
            case .audio:
                Image(systemName: "music.note")
                    .foregroundColor(.purple)
            case .document:
                Image(systemName: "doc.fill")
                    .foregroundColor(.gray)
            case .archive:
                Image(systemName: "archivebox.fill")
                    .foregroundColor(.brown)
            case .unknown:
                Image(systemName: "questionmark.circle.fill")
                    .foregroundColor(.gray)
            }
        }
        .frame(width: 30)
    }

    private func formatFileSize(_ size: Int64) -> String {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter.string(fromByteCount: size)
    }

    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .none
        return formatter.string(from: date)
    }
}

struct NASFileListView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationView {
            NASFileListView(viewModel: NASClientViewModel())
        }
    }
}