import SwiftUI
import TrendingKit

struct ContentView: View {
    @State private var model = TrendingModel()

    var body: some View {
        TrendingBrowserView(
            load: model.load,
            isLoading: model.isLoading,
            period: $model.period,
            onRefresh: { Task { await model.refresh() } }
        )
        .task(id: model.period) { await model.refresh() }
    }
}
