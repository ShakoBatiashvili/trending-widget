import Observation
import TrendingKit
import WidgetKit

@MainActor
@Observable
final class TrendingModel {
    var period: TrendingPeriod = .daily
    private(set) var load: TrendingLoad?
    private(set) var isLoading = false

    @ObservationIgnored private let service = TrendingService()
    @ObservationIgnored private var generation = 0

    /// Shows the remembered copy at once, then fetches. A newer call (period switched) wins.
    func refresh() async {
        generation += 1
        let mine = generation
        let requested = period
        isLoading = true
        if load?.snapshot?.period != requested, let cached = service.cached(period: requested) {
            load = .cached(cached, error: "")
        }
        let result = await service.refresh(period: requested)
        guard mine == generation else { return } // superseded
        load = result
        isLoading = false
        if !result.isFailure {
            // Make any widgets already on the desktop pick up the new data.
            WidgetCenter.shared.reloadAllTimelines()
        }
    }
}
