import SwiftUI

struct ContentView: View {
    @StateObject private var viewModel = NASClientViewModel()

    var body: some View {
        NavigationView {
            NASFileListView(viewModel: viewModel)
                .navigationTitle("NAS Files")
                .navigationBarTitleDisplayMode(.large)
        }
        .onAppear {
            viewModel.connectToNAS()
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}