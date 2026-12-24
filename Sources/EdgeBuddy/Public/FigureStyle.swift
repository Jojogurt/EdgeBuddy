/// How the figure gets onto an anchor's edge. Never instantly: it always
/// comes out from behind the view.
public enum FigureEntrance: Equatable, Sendable {
    /// Hands grab the edge, it hangs behind the view, pulls itself up, puts a
    /// knee on the edge and stands up (~1.4 s).
    case climb
    /// Springs straight up from behind the view with a small overshoot.
    case spring
}

/// Everything about the figure a screen may tune; the action itself is
/// drawn at random by the stage.
public struct FigureStyle: Equatable, Sendable {
    /// How the figure comes out from behind an anchor (and, played in
    /// reverse, how it goes back).
    public var entrance: FigureEntrance
    /// Playback speed: 2 = twice as fast, 0.5 = half speed.
    public var tempo: Double
    /// How long the figure stays hidden after its stage appears before it
    /// first comes out, seconds — a random value in this range each time,
    /// scaled by 1/`tempo`. A single value (`1...1`) is fixed; `0...0` comes
    /// out at once. Only the first entrance waits: later cycles have their
    /// own pauses and a tap moves it at once.
    public var appearDelay: ClosedRange<Double>
    /// How many actions the figure plays each time it comes out, a random
    /// count in this range: between them it stands a moment (the same action
    /// may come again), then it goes back behind the card. Only while it
    /// loops; a scroll ends the run after the action playing. Counts below
    /// 1 count as 1; `1...1` (the default) = one action per appearance.
    public var actionsPerCycle: ClosedRange<Int>

    /// The default `appearDelay`, seconds.
    public static let defaultAppearDelay: ClosedRange<Double> = 1.5...3.0

    /// A style with the given entrance, tempo and first-entrance delay.
    ///
    /// - Parameters:
    ///   - entrance: how the figure comes out; `.climb` by default.
    ///   - tempo: playback speed, 1 by default.
    ///   - appearDelay: seconds hidden before the first entrance after the
    ///     stage appears, drawn at random from this range; 1.5…3 by default,
    ///     `0...0` for none.
    ///   - actionsPerCycle: how many actions it plays each time it comes
    ///     out, drawn from this range; `1...1` by default.
    public init(
        entrance: FigureEntrance = .climb, tempo: Double = 1,
        appearDelay: ClosedRange<Double> = FigureStyle.defaultAppearDelay,
        actionsPerCycle: ClosedRange<Int> = 1...1
    ) {
        self.entrance = entrance
        self.tempo = tempo
        self.appearDelay = appearDelay
        self.actionsPerCycle = actionsPerCycle
    }

    /// How many actions the next appearance plays: a random
    /// `actionsPerCycle`, at least 1.
    func actionCount(using generator: inout some RandomNumberGenerator) -> Int {
        let range = max(actionsPerCycle.lowerBound, 1)...max(actionsPerCycle.upperBound, 1)
        return Int.random(in: range, using: &generator)
    }

    /// The wait before the first entrance: a random `appearDelay`, scaled
    /// by 1/`tempo`; 0 = come out at once.
    func entranceDelay(using generator: inout some RandomNumberGenerator) -> Double {
        // An hour is as good as never; an endless range can't be drawn from.
        func seconds(_ bound: Double) -> Double { min(max(bound, 0), 3600) }
        let range = seconds(appearDelay.lowerBound)...seconds(appearDelay.upperBound)
        guard range.upperBound > 0 else { return 0 }
        return Double.random(in: range, using: &generator) / pace
    }

    /// `tempo` as played: at least 0.1; 1 when it isn't a number.
    var pace: Double { tempo.isFinite ? max(tempo, 0.1) : 1 }

    /// The default style: it climbs out, at normal speed.
    public static let standard = FigureStyle()
}
