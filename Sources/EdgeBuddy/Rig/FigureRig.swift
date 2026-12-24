import CoreGraphics
import Foundation

/// What the peeking figure does after it steps onto the card's edge. The
/// stage draws one at random each cycle (`FigureRepertoire`).
enum FigureAction: CaseIterable, Equatable, Sendable {
    /// Hands on hips, a short nod — the resting state every action ends in.
    case rest
    /// A greeting.
    case wave
    case jumpingJacks
    /// A side bend.
    case sideStretch
    /// Marching in place: knees up, arms pumping.
    case march
    /// Turns sideways, lies down flat on the card's edge and inches along it
    /// like a caterpillar — hips up into an inverted V, hands reach forward,
    /// flat again — then gets back up (`FigureTimeline.walkDistance`).
    case wormWalk
    /// Cartwheels into a handstand on the card's edge, wobbles, comes back.
    case handstand
    /// Turns sideways and runs along the card's edge, toward the wider side
    /// on the top, as far as its steps carry it: the feet plant on the edge
    /// and slide back at a steady pace with a flight phase between steps
    /// (`FigureJoints.edgeRun(phase:)`, the same rig in profile), and the
    /// figure moves `FigureJoints.edgeRunStride` grid units per cycle
    /// (`FigureTimeline.walkDistance`). As many cycles as fit, up to the
    /// action's repeats; the loader's own run in place is another stride
    /// (`FigureJoints.run(phase:)`).
    case run
    /// A nap on the card's edge: a big yawn, kneels and lies down on its
    /// side along the edge, the head on one hand, and sleeps, breathing
    /// slowly while Z glyphs rise beside the head (`SnoozeZs`); startles
    /// awake, kneels, stands up and shakes the head. Long, so drawn less
    /// often than the others (`FigureRepertoire.weight`).
    case nap
    /// Slips on the card's edge as on a banana peel: a step, the foot
    /// shoots forward, the body tips back and drops behind the card; the
    /// hands catch the edge, it turns to the front while hidden, pulls up
    /// for a look around, climbs back up like the climb's entrance and
    /// wipes the brow.
    case slip
    /// A winner on the podium: crouches, springs up with both arms in a V,
    /// hops on the spot, then stands tall with the arms up and nods side to
    /// side before they come down.
    case celebrate
    /// A winner with champagne: a bottle pops into the hand, is shaken hard
    /// and goes off to the right (a cork, a burst of spray), shaken again
    /// and goes off to the left (`ChampagneSpray`); a swig, and it is gone.
    case champagne
    /// A bodybuilder on stage: a front double biceps, then most muscular,
    /// a side chest, one biceps (the other arm down) and abs and thigh,
    /// each squeezed.
    case flex
    /// Bottom edge: swings on its hands like a pendulum, legs trailing.
    case swing
    /// Bottom edge: pulls itself up until the head reaches the edge.
    case pullUp
    /// Side edge: a human flag — hands wide apart on the edge, the body held
    /// out flat beside the card.
    case flag
    /// Side edge: turns to the card and climbs up the outside of its edge
    /// hand over hand (`FigureTimeline.walkDistance`).
    case climb

    /// The action's name, as the stage and pins refer to it (`FigurePin.action`).
    var name: String { String(describing: self) }

    /// The action called `name`; nil = no such action.
    init?(name: String) {
        guard let action = Self.allCases.first(where: { $0.name == name }) else { return nil }
        self = action
    }
}

/// The stage's view of an edge (`FigureEdge` is public). Inside the stage
/// the sides are physical: leading = left (`FigureEdges.physical(for:)`).
extension FigureEdge {
    var isSide: Bool { self == .leading || self == .trailing }

    /// The `FigureEdges` member for this edge.
    var member: FigureEdges {
        switch self {
        case .top: .top
        case .bottom: .bottom
        case .leading: .leading
        case .trailing: .trailing
        }
    }

    /// How often this edge is drawn among the allowed, visible ones:
    /// evenly, 25% each.
    var weight: Double { 0.25 }
}

/// Random spice for one looped cycle (`peekingFigure(_:loops:)`): how long
/// it stands before and after the action, how many times the action repeats,
/// how it leaves and how long it stays hidden. `.standard` = a single play
/// with the canvas counts that ends standing.
struct FigureVariation: Equatable, Sendable {
    /// Standing at rest after the entrance, before the action, seconds.
    var holdBefore: Double = 0
    /// Repetitions of the action's beat (waves, jacks, step pairs, run
    /// cycles, stretches, nods); nil = the canvas count.
    var repeats: Int?
    /// Standing at rest after the action, before leaving, seconds.
    var holdAfter: Double = 0
    /// Leaves behind the card with this entrance played in reverse; nil = it
    /// stays standing.
    var exit: FigureEntrance?
    /// Hidden behind the card after the exit, before the next cycle, seconds.
    var hiddenPause: Double = 0
    /// Multiplies the style's tempo for this cycle.
    var tempoScale: Double = 1

    static let standard = FigureVariation()

    static let holdBeforeRange = 0.4...1.6
    static let holdAfterRange = 0.5...2.0
    static let hiddenPauseRange = 0.8...3.2
    static let tempoScaleRange = 0.88...1.15

    /// Repetition range per action (canvas count inside it).
    static func repeatRange(_ action: FigureAction) -> ClosedRange<Int> {
        switch action {
        case .rest: 1...2
        case .wave, .jumpingJacks, .march, .wormWalk: 2...4
        case .sideStretch: 1...2
        case .handstand: 1...3
        case .run: 3...5
        case .swing, .flag, .climb: 2...4
        case .pullUp: 1...3
        case .celebrate: 2...4
        case .champagne, .flex: 1...2
        case .nap: 2...3
        case .slip: 1...2
        }
    }

    /// One looped cycle of `action`, leaving with `exit`.
    static func random(
        for action: FigureAction, exit: FigureEntrance, using generator: inout some RandomNumberGenerator
    ) -> FigureVariation {
        random(repeats: repeatRange(action), exit: exit, using: &generator)
    }

    /// One looped cycle of an action repeated within `repeats`, leaving with `exit`.
    static func random(
        repeats: ClosedRange<Int>, exit: FigureEntrance, using generator: inout some RandomNumberGenerator
    ) -> FigureVariation {
        FigureVariation(
            holdBefore: .random(in: holdBeforeRange, using: &generator),
            repeats: .random(in: repeats, using: &generator),
            holdAfter: .random(in: holdAfterRange, using: &generator),
            exit: exit,
            hiddenPause: .random(in: hiddenPauseRange, using: &generator),
            tempoScale: .random(in: tempoScaleRange, using: &generator)
        )
    }

    /// This cycle as one action of a run (`FigureStyle.actionsPerCycle`):
    /// while the run `continues` it ends out — no exit, so no `holdAfter`
    /// and no hidden pause; the next action's `holdBefore` is the pause
    /// between them. On the top and the bottom it ends standing (hanging);
    /// at a side in the action's held pose, from where the next action
    /// leaves its own way to come out elsewhere (`FigureChain.Step.relocate`).
    func chained(continues: Bool) -> FigureVariation {
        guard continues else { return self }
        var variation = self
        variation.exit = nil
        variation.holdAfter = 0
        variation.hiddenPause = 0
        return variation
    }

    /// Going back behind the card at once (a run cut short by a scroll):
    /// the rest pose once, no holds, out with `exit`, then hidden a while.
    /// At a side (no rest there) straight back the way of the action it is
    /// in, from the pose shown.
    static func leaving(exit: FigureEntrance, using generator: inout some RandomNumberGenerator) -> FigureVariation {
        FigureVariation(
            repeats: 1, exit: exit, hiddenPause: .random(in: hiddenPauseRange, using: &generator)
        )
    }
}

/// What comes after one action of a run (`FigureStyle.actionsPerCycle`).
enum FigureChain {
    enum Step: Equatable {
        /// The next action of the run, from where it stands.
        case next
        /// The next action of the run, elsewhere: back behind the card the
        /// way of the action it is in, then straight out at another edge or
        /// anchor (like a tap) — where it cannot stand (a side).
        case relocate
        /// Back behind the card now (the run is over or a scroll cut it; or
        /// it would stand where it cannot: it then waits hidden).
        case leave
        /// Stays standing (a celebration holds the stage, or idle motion is off).
        case stand
    }

    /// After an action that ended out because the run went on, with `left`
    /// actions still owed. `canStand` false: where it is the character has
    /// no rest (the human at a side), so it never stands or goes on there.
    static func afterAction(
        left: Int, isScrolling: Bool, canLoop: Bool, isWaiting: Bool, canStand: Bool = true
    ) -> Step {
        if isWaiting || !canLoop { return canStand ? .stand : .leave }
        guard left > 0, !isScrolling else { return .leave }
        return canStand ? .next : .relocate
    }
}

/// What a tap on the figure does (`PeekingFigureView.tapped()`): it always
/// goes back behind the card and comes out again, except where it holds
/// still on purpose (a pin, Reduce Motion).
enum FigureTap {
    enum Response: Equatable {
        /// Nothing happens: pinned, or Reduce Motion (no motion to play).
        case ignore
        /// Duck behind the card, come out elsewhere, play a new action.
        case relocate
        /// The stage waits (`isWaiting`): duck behind the card and come out
        /// again on a top (the same card's when it fits), resting — no
        /// action; the cycle carries on once the wait ends. A tap never
        /// leaves the figure standing there unanswered.
        case relocateResting
    }

    static func response(reduceMotion: Bool, isWaiting: Bool, isPinned: Bool) -> Response {
        if reduceMotion || isPinned { return .ignore }
        return isWaiting ? .relocateResting : .relocate
    }
}

/// Joint angles of the figure rig, in degrees. A segment at angle `a` points
/// along `(sin a, cos a)` in the 100×84 grid: 0 = down, 90 = right, 180 = up,
/// -90 = left. Upper arms and thighs are absolute, elbows and knees bend
/// relative to them. 1:1 with the "Sztafeta" canvas (`C_ludzik`).
struct FigureJoints: Equatable, Sendable {
    var armL: Double
    var elbowL: Double
    var armR: Double
    var elbowR: Double
    var legL: Double
    var kneeL: Double
    var legR: Double
    var kneeR: Double
    /// Torso tilt around the hip (+ = right). Arms turn with the torso.
    var lean: Double
    /// Body offset in grid units (- = up). 64 hides the figure behind the card.
    var y: Double
    /// Head tilt on top of the lean.
    var tilt: Double
    /// 0 = seen from the front, 1 = in profile (the run): shoulders and hips
    /// close to one point, the far limbs (`L`) fade to `farLimbOpacity`.
    /// Blends, so the figure turns instead of snapping.
    var profile: Double = 0
    /// Horizontal mirror around the hip: 1 = as drawn, -1 = mirrored (a run
    /// to the left). Values in between squash the figure mid-turn.
    var facing: Double = 1
    /// Body offset in grid units (+ = right) — the side and bottom edges.
    var x: Double = 0
    /// The champagne bottle in the `R` hand: 0 = none, 1 = full size
    /// (it grows in and shrinks away with the blend).
    var bottle: Double = 0
    /// Where the bottle's neck points, an absolute angle like the joints'
    /// (180 = up), mirrored with `facing`.
    var bottleAngle: Double = 180
    /// How hard the bottle sprays, 0…1 (`ChampagneSpray`).
    var spray: Double = 0
    /// Biceps bulging on both upper arms, 0 = none, 1 = flexed.
    var flex: Double = 0

    /// Opacity of the far arm and leg in profile (canvas `S_loadery`).
    static let farLimbOpacity = 0.45

    /// Hands on hips (elbows out), standing straight on the card's edge.
    static let rest = FigureJoints(
        armL: -50, elbowL: 103, armR: 50, elbowR: -103,
        legL: -5, kneeL: 0, legR: 5, kneeR: 0, lean: 0, y: 0, tilt: 0
    )

    /// One step of the run, seen from the side facing right (canvas
    /// `S_loadery`, 1:1). `phase` in steps: one full cycle (both legs) is
    /// `runCycle` seconds. Near limbs are `R`, far limbs `L`.
    static func run(phase: Double) -> FigureJoints {
        let phi = 2 * .pi * phase
        let s = sin(phi)
        func knee(_ sv: Double) -> Double { -(12 + 58 * (1 - sv) / 2) }
        return FigureJoints(
            armL: 42 * s, elbowL: 88, armR: -42 * s, elbowR: 88,
            legL: -38 * s, kneeL: knee(-s), legR: 38 * s, kneeR: knee(s),
            lean: 9, y: -2.5 * abs(cos(phi)), tilt: 0, profile: 1, facing: 1
        )
    }

    /// Length of one run cycle (two steps), seconds at tempo 1.
    static let runCycle = 0.66

    /// The edge run's half stride, grid units: the planted foot goes from
    /// `+edgeRunHalfStride` to `-edgeRunHalfStride` relative to the hip.
    static let edgeRunHalfStride = 16.0
    /// The share of a cycle each foot stays planted (under half, so there
    /// is a flight phase between the steps).
    static let edgeRunStance = 0.36
    /// Grid units the figure travels per cycle: the planted foot's way back
    /// (`2 * half stride`) per stance share, so the ground speed is constant
    /// and equals the planted foot's.
    static let edgeRunStride = 2 * edgeRunHalfStride / edgeRunStance

    /// The run along the card's edge, seen from the side facing right: feet
    /// that plant on the edge and slide back at a steady pace (the figure
    /// moves `edgeRunStride` grid units per cycle), a flight phase between
    /// steps, the swing foot kicking up behind first. Unlike the loader's
    /// run in place (`run(phase:)`), whose feet slide on the ground. `phase`
    /// in cycles (one cycle = `runCycle` seconds, two steps); `y` is set
    /// so the planted foot stands on `FigureEdgePoses.groundY`.
    static func edgeRun(phase: Double) -> FigureJoints {
        let half = edgeRunHalfStride, beta = edgeRunStance
        let baseHeight = 29.6, bob = 1.2, liftHeight = 17.0, kick = 0.32, fly = 2.2
        func wrap(_ x: Double) -> Double { x - x.rounded(.down) }
        func smooth(_ x: Double) -> Double { x * x * (3 - 2 * x) }
        /// Foot x relative to the hip, its lift above the edge, and how far
        /// through the stance (nil in the swing).
        func foot(_ p: Double) -> (x: Double, lift: Double, stance: Double?) {
            let p = wrap(p)
            if p < beta {
                let u = p / beta
                return (half - 2 * half * u, 0, u)
            }
            let w = (p - beta) / (1 - beta)
            let along = w < kick ? 0.12 * (w / kick) : 0.12 + 0.88 * smooth((w - kick) / (1 - kick))
            let rise = w < kick ? sin(.pi / 2 * w / kick) : cos(.pi / 2 * (w - kick) / (1 - kick))
            return (-half + 2 * half * along, liftHeight * pow(max(rise, 0), 1.2), nil)
        }
        let near = foot(phase), far = foot(phase + 0.5)
        let height: Double
        if let u = near.stance ?? far.stance {
            height = baseHeight - bob * sin(.pi * u)
        } else {
            let q = wrap(phase).truncatingRemainder(dividingBy: 0.5)
            height = baseHeight + fly * sin(.pi * (q - beta) / (0.5 - beta))
        }
        /// Two-bone IK to a foot at (`x`, `lift` above the edge); the knee bends forward.
        func leg(_ foot: (x: Double, lift: Double, stance: Double?)) -> (leg: Double, knee: Double) {
            let fy = height - foot.lift
            let reach = min(hypot(foot.x, fy), 33.9)
            let toward = atan2(foot.x, fy) * 180 / .pi
            let bend = acos(reach / 34) * 180 / .pi
            return (toward + bend, -2 * bend)
        }
        let r = leg(near), l = leg(far)
        let swing = cos(2 * .pi * phase)
        return FigureJoints(
            armL: 46 * swing, elbowL: 86 + 14 * swing, armR: -46 * swing, elbowR: 86 - 14 * swing,
            legL: l.leg, kneeL: l.knee, legR: r.leg, kneeR: r.knee,
            lean: 10, y: FigureEdgePoses.groundY - 70 - height, tilt: 0, profile: 1, facing: 1
        )
    }

    /// The run's speed at `phase` of a run of `cycles`, 1 = full: the first
    /// step pushes off from a slow start, the last one slows down.
    static func edgeRunPace(phase: Double, of cycles: Double) -> Double {
        func smooth(_ x: Double) -> Double {
            let x = min(max(x, 0), 1)
            return x * x * (3 - 2 * x)
        }
        return min(0.5 + 0.5 * smooth(phase / edgeRunStance), 1 - 0.3 * smooth((phase - cycles + 0.5) / edgeRunStance))
    }

    /// A copy with some joints changed.
    func with(_ change: (inout FigureJoints) -> Void) -> FigureJoints {
        var copy = self
        change(&copy)
        return copy
    }

    /// Linear blend of every joint, `t` in 0…1 (may overshoot for back-out).
    func interpolated(to other: FigureJoints, _ t: Double) -> FigureJoints {
        zipped(other) { $0 + ($1 - $0) * t }
    }

    /// Every joint of the two poses combined by `f`.
    func zipped(_ other: FigureJoints, _ f: (Double, Double) -> Double) -> FigureJoints {
        FigureJoints(
            armL: f(armL, other.armL), elbowL: f(elbowL, other.elbowL),
            armR: f(armR, other.armR), elbowR: f(elbowR, other.elbowR),
            legL: f(legL, other.legL), kneeL: f(kneeL, other.kneeL),
            legR: f(legR, other.legR), kneeR: f(kneeR, other.kneeR),
            lean: f(lean, other.lean), y: f(y, other.y), tilt: f(tilt, other.tilt),
            profile: f(profile, other.profile), facing: f(facing, other.facing), x: f(x, other.x),
            bottle: f(bottle, other.bottle), bottleAngle: f(bottleAngle, other.bottleAngle),
            spray: f(spray, other.spray), flex: f(flex, other.flex)
        )
    }
}

/// A hand or a foot of the rig: the end of a two-bone chain (upper arm and
/// forearm, thigh and shin).
enum FigureLimb: CaseIterable, Sendable {
    case armL, armR, legL, legR

    var isArm: Bool { self == .armL || self == .armR }

    /// Lengths of the chain's two bones, grid units.
    var bones: (upper: Double, lower: Double) {
        isArm
            ? (FigureSkeleton.upperArm, FigureSkeleton.forearm)
            : (FigureSkeleton.thigh, FigureSkeleton.shin)
    }
}

extension FigureJoints {
    /// The chain's first angle (upper arm, thigh) and its bend (elbow, knee).
    subscript(limb: FigureLimb) -> (angle: Double, bend: Double) {
        get {
            switch limb {
            case .armL: (armL, elbowL)
            case .armR: (armR, elbowR)
            case .legL: (legL, kneeL)
            case .legR: (legR, kneeR)
            }
        }
        set {
            switch limb {
            case .armL: (armL, elbowL) = newValue
            case .armR: (armR, elbowR) = newValue
            case .legL: (legL, kneeL) = newValue
            case .legR: (legR, kneeR) = newValue
            }
        }
    }

    /// A copy with `limb` re-solved by two-bone IK so its end (hand or foot,
    /// as drawn — `facing` included) sits on `target`; out of reach it
    /// straightens toward it. The bend keeps its current sign (the elbow or
    /// knee stays on its side) unless `side` picks one, and the angle stays within half a turn of the
    /// current one, so blends from here never swing the long way round.
    func placing(_ limb: FigureLimb, at target: CGPoint, bend side: Double? = nil) -> FigureJoints {
        // Mid-turn the figure is squashed to a line: nothing to solve.
        guard abs(facing) > 0.2 else { return self }
        let skeleton = FigureSkeleton(self)
        let hip = skeleton.hip
        // Solve before the facing mirror (around the hip).
        func unmirrored(_ point: CGPoint) -> CGPoint {
            CGPoint(x: hip.x + (point.x - hip.x) / facing, y: point.y)
        }
        let root = unmirrored(skeleton.chain(limb)[0])
        let goal = unmirrored(target)
        let dx = Double(goal.x - root.x), dy = Double(goal.y - root.y)
        let (upper, lower) = limb.bones
        let reach = min(max(hypot(dx, dy), abs(upper - lower) + 1e-6), upper + lower)
        func degrees(cosine: Double) -> Double { acos(min(max(cosine, -1), 1)) * 180 / .pi }
        let atRoot = degrees(cosine: (upper * upper + reach * reach - lower * lower) / (2 * upper * reach))
        let atJoint = degrees(cosine: (upper * upper + lower * lower - reach * reach) / (2 * upper * lower))
        let current = self[limb]
        let sign: Double = (side ?? current.bend) >= 0 ? 1 : -1
        // Arms turn with the torso (`FigureSkeleton`), legs don't.
        var angle = atan2(dx, dy) * 180 / .pi - sign * atRoot + (limb.isArm ? lean : 0)
        angle += 360 * ((current.angle - angle) / 360).rounded()
        var copy = self
        copy[limb] = (angle, sign * (180 - atJoint))
        return copy
    }

    /// The same drawing seen the other way round: `facing` negated, every
    /// angle negated and the `L` and `R` limbs swapped, so the figure looks
    /// exactly as before (from the front; in profile the faded far limbs
    /// swap). Lets a turn happen in front view without squashing it flat.
    var flippedFacing: FigureJoints {
        with {
            $0.armL = -armR; $0.elbowL = -elbowR; $0.armR = -armL; $0.elbowR = -elbowL
            $0.legL = -legR; $0.kneeL = -kneeR; $0.legR = -legL; $0.kneeR = -kneeL
            $0.lean = -lean; $0.tilt = -tilt; $0.facing = -facing
        }
    }

    /// `placing(_:at:)` with the elbow or knee on whichever side lies nearer
    /// to where this pose's own angles put it (the sketches' IK): a reach
    /// that keeps the joint where it was instead of a fixed bend side.
    func placingNearest(_ limb: FigureLimb, at target: CGPoint) -> FigureJoints {
        let guide = FigureSkeleton(self).chain(limb)[1]
        func gap(_ pose: FigureJoints) -> Double {
            let joint = FigureSkeleton(pose).chain(limb)[1]
            return hypot(Double(joint.x - guide.x), Double(joint.y - guide.y))
        }
        let positive = placing(limb, at: target, bend: 1), negative = placing(limb, at: target, bend: -1)
        return gap(positive) <= gap(negative) ? positive : negative
    }

    /// A copy with each given hand or foot placed on its point (`placing(_:at:)`).
    func placing(
        armL l: CGPoint? = nil, armR r: CGPoint? = nil, legL fl: CGPoint? = nil, legR fr: CGPoint? = nil
    ) -> FigureJoints {
        [(FigureLimb.armL, l), (.armR, r), (.legL, fl), (.legR, fr)].reduce(self) { pose, item in
            item.1.map { pose.placing(item.0, at: $0) } ?? pose
        }
    }
}

/// How a hand or foot moves over a keyframe segment when it is placed
/// rather than swung by its joint angles (`LimbPaths`): along the straight
/// line between where it is at the segment's two ends, with the segment's
/// easing — so a grip stays put, or slides exactly as far as the figure
/// travels — lifted by `lift` half-way (a step or a reach).
struct LimbPath: Equatable, Sendable {
    /// Offset at the middle of the segment, grid units as drawn (fading in
    /// and out along a half sine); zero = it stays on its line.
    var lift = CGVector.zero
    /// The side the elbow or knee bends to (the sign of its bend); nil = as
    /// the blended pose has it.
    var bend: Double?
    /// The elbow or knee on whichever side is nearer to where the blended
    /// angles put it (`FigureJoints.placingNearest`), `bend` ignored.
    var nearest = false

    /// A grip or a planted foot: on the line, no lift.
    static let held = LimbPath()

    /// On the line, the joint on its nearer side (`nearest`).
    static let natural = LimbPath(nearest: true)

    /// Lifted by `dx`, `dy` half-way.
    static func lifted(_ dx: Double, _ dy: Double) -> LimbPath {
        LimbPath(lift: CGVector(dx: dx, dy: dy))
    }
}

/// The hands and feet a keyframe segment places (`FigureTimeline.Keyframe.limbs`);
/// nil = swung by the blended joint angles.
struct LimbPaths: Equatable, Sendable {
    var armL: LimbPath?
    var armR: LimbPath?
    var legL: LimbPath?
    var legR: LimbPath?

    /// Nothing placed.
    static let none = LimbPaths()
    /// Both hands keep their grips.
    static let hands = LimbPaths(armL: .held, armR: .held)
    /// Both feet stay planted.
    static let feet = LimbPaths(legL: .held, legR: .held)

    var isEmpty: Bool { self == .none }

    subscript(limb: FigureLimb) -> LimbPath? {
        switch limb {
        case .armL: armL
        case .armR: armR
        case .legL: legL
        case .legR: legR
        }
    }
}

/// Poses of the bottom and side edges (canvas `S_ludzik_krawedzie`, 1:1)
/// and the top edge's floor work (worm walk, handstand). Hands on an edge
/// are held by two-bone IK: solved once for the keyframes, and again while
/// sampling the segments between them (`LimbPaths`), so the grips stay put
/// while the body moves.
enum FigureEdgePoses {
    private static let rest = FigureJoints.rest

    // MARK: Bottom — hanging under the card's edge (grid y `bottomEdgeY`)

    /// The card's bottom edge in the rig's grid: the hanging hands grip it.
    static let bottomEdgeY = 18.0

    /// Hanging straight-armed under the edge — the bottom's rest.
    static let hang = rest.with {
        $0.armL = -168; $0.elbowL = 0; $0.armR = 168; $0.elbowR = 0; $0.legL = -3; $0.legR = 3
    }
    /// The bottom's nod: hanging, head tilted.
    static let hangSag = hang.with { $0.legL = -5; $0.legR = 5; $0.tilt = 5 }
    /// Where the hanging hands hold the edge (`hang`'s hands).
    static let gripL = FigureSkeleton(hang).armL[2]
    static let gripR = FigureSkeleton(hang).armR[2]
    /// The hands on their grips with the elbows bent outward — a wide-grip
    /// pull-up seen from the front: the left elbow bends to the left (a
    /// negative bend), the right one to the right.
    private static func gripping(_ pose: FigureJoints) -> FigureJoints {
        pose.with { $0.elbowL = -1; $0.elbowR = 1 }.placing(armL: gripL, armR: gripR)
    }
    static let pullMid = gripping(rest.with {
        $0.armL = -165; $0.armR = 165
        $0.legL = -4; $0.kneeL = 8; $0.legR = 4; $0.kneeR = -8; $0.y = -4.6
    })
    /// Gathering for the pull: the feet draw up a little, the head comes back.
    static let pullDead = hang.with { $0.legL = -8; $0.kneeL = 14; $0.legR = 8; $0.kneeR = -14; $0.tilt = -4 }
    /// Pulled up, the head at the edge, knees drawn up, elbows out.
    static let pullTop = gripping(rest.with {
        $0.armL = -155; $0.armR = 155
        $0.legL = -6; $0.kneeL = 18; $0.legR = 6; $0.kneeR = -18; $0.y = -8
    })
    /// Fully behind the card, above its bottom edge.
    static let hangHidden = pullTop.with { $0.y = -96 }
    /// Swinging on its hands: the arms at `angle` (+ = the body to the
    /// right), the body hanging from the shoulders at `body`, the legs at
    /// `legs`, the knees giving by `knees`. As low as the longer arm reaches,
    /// so the body rides up toward the ends of the arc.
    static func swinging(_ angle: Double, body: Double, legs: Double, knees: Double) -> FigureJoints {
        func pose(_ drop: Double) -> FigureJoints {
            let arms = angle * .pi / 180, torso = body * .pi / 180
            return rest.with {
                $0.armL = -168; $0.armR = 168; $0.lean = -body; $0.tilt = body * 0.3
                $0.x = (gripL.x + gripR.x) / 2 + drop * sin(arms) + 22 * sin(torso) - 50
                $0.y = (gripL.y + gripR.y) / 2 + drop * cos(arms) + 22 * cos(torso) - 70
                $0.legL = legs - 3; $0.legR = legs + 3; $0.kneeL = knees; $0.kneeR = knees
            }
        }
        func reaches(_ pose: FigureJoints) -> Bool {
            let s = FigureSkeleton(pose), arm = FigureSkeleton.upperArm + FigureSkeleton.forearm
            return hypot(s.armL[0].x - gripL.x, s.armL[0].y - gripL.y) <= arm
                && hypot(s.armR[0].x - gripR.x, s.armR[0].y - gripR.y) <= arm
        }
        var low = 20.0, high = 30.0
        for _ in 0..<30 {
            let middle = (low + high) / 2
            if reaches(pose(middle)) { low = middle } else { high = middle }
        }
        return gripping(pose(low))
    }
    /// The pendulum's ends: straight arms, the feet thrown on past the body.
    static let swingRight = swinging(17, body: 10, legs: 20, knees: -7)
    static let swingLeft = swinging(-17, body: -10, legs: -20, knees: 7)
    /// Through the bottom of the arc, heading left or right, the legs trailing.
    static let swingThroughLeft = swinging(0, body: 2, legs: 8, knees: 5)
    static let swingThroughRight = swinging(0, body: -2, legs: -8, knees: -5)
    /// The first push that gets it going, and the last swing dying down.
    static let swingPush = swinging(-6, body: -4, legs: -13, knees: 9)
    static let swingFade = swinging(-7, body: -4, legs: -9, knees: 2)
    /// Hands on the grips under the bottom edge, elbows bending outward
    /// whenever the arms bend (`gripping`).
    static let hangGrips = LimbPaths(armL: LimbPath(bend: -1), armR: LimbPath(bend: 1))

    // MARK: Side — drawn at the trailing edge (grid x `sideEdgeX`), card to the left

    /// The card's side edge in the rig's grid. The card hides the figure:
    /// everything left of the edge is behind it (only the hands wrapped on
    /// the edge show, `sideMaskX`); the figure plays right of it, outside.
    static let sideEdgeX = 100.0
    /// The vertical line the side grips sit on (hands wrapped on the edge).
    static let sideGripX = sideEdgeX - 2.5
    /// Where the drawn side box starts: the gripping hands' caps show, the
    /// rest of the card hides the figure.
    static let sideMaskX = sideGripX - Double(FigureSkeleton.limbWidth) / 2

    /// Fully behind the card, left of its side edge (and of `sideMaskX`):
    /// standing, one hand down by the edge, the other on the hip. A side has
    /// no rest out from behind the card — the figure only shows there while
    /// it flags or climbs (`route(for:)`) — so this is also its rest pose
    /// (`FigureTimeline.restPose`).
    static let sideHidden = rest.with {
        $0.armL = -60; $0.elbowL = -60; $0.legL = -4; $0.legR = 6
        $0.lean = 6; $0.x = 14; $0.tilt = -8
    }

    /// Where the flag holds the edge: the upper hand high on a straight arm
    /// (pulling), the lower one well down on it (pushing).
    static let flagGripTop = CGPoint(x: sideGripX, y: 35)
    static let flagGripBottom = CGPoint(x: sideGripX, y: 76)
    /// The flag's body held out sideways from the edge: torso flat, head to
    /// the card, the upper shoulder (`R`) above the lower (`L`).
    private static let flagBody = rest.with {
        $0.armL = -140; $0.elbowL = -1; $0.armR = -220; $0.elbowR = 1
        $0.legL = 95; $0.legR = 85; $0.lean = -90; $0.x = 94; $0.y = -14
    }
    /// The flag: hands wide apart on the card's edge, the body straight out
    /// beside the card, legs scissoring between `flagA` and `flagB`. Past a
    /// card near the screen's edge it is cut there.
    static let flagA = flagBody.placing(armL: flagGripBottom, armR: flagGripTop)
    static let flagB = flagBody.with { $0.legL = 80; $0.legR = 100 }.placing(armL: flagGripBottom, armR: flagGripTop)
    /// Half-way out into the flag (`flagEntranceSteps`): hands already on
    /// the flag's grips, body tilted 45°, knees bent.
    static let flagSwing = rest.with {
        $0.armL = -100; $0.elbowL = -1; $0.armR = -200; $0.elbowR = 1
        $0.legL = 40; $0.kneeL = -20; $0.legR = 20; $0.kneeR = -10
        $0.lean = -45; $0.x = 80; $0.y = -6; $0.tilt = 15
    }.placing(armL: flagGripBottom, armR: flagGripTop)

    /// How far the climb rises per half-cycle (one hand's pull), grid
    /// units: each hand and foot moves this much along the edge, so a held
    /// one stays put on the card while the figure travels.
    static let climbReach = 26.0
    /// The line the climbing feet press on: the card's edge.
    static let climbFootX = sideEdgeX - 0.5
    /// The high hand (`climbA`'s right) and the low foot, grid y.
    private static let climbHandTop = 26.0
    private static let climbFootBottom = 102.0
    /// Outside the card in profile, facing it: hip past the edge, elbows
    /// down, knees up toward the card.
    private static let climbBody = rest.with {
        $0.armL = 0; $0.elbowL = 60; $0.armR = 0; $0.elbowR = 60
        $0.legL = 0; $0.kneeL = -60; $0.legR = 0; $0.kneeR = -60
        $0.lean = 8; $0.x = 64; $0.y = 2; $0.profile = 1; $0.facing = -1
    }
    /// Climbing up the outside of the side edge, hand over hand: the right
    /// hand and the left foot high, the others a reach lower; `climbB` swaps them.
    static let climbA = climbBody.placing(
        armL: CGPoint(x: sideGripX, y: climbHandTop + climbReach), armR: CGPoint(x: sideGripX, y: climbHandTop),
        legL: CGPoint(x: climbFootX, y: climbFootBottom - climbReach), legR: CGPoint(x: climbFootX, y: climbFootBottom)
    )
    static let climbB = climbBody.placing(
        armL: CGPoint(x: sideGripX, y: climbHandTop), armR: CGPoint(x: sideGripX, y: climbHandTop + climbReach),
        legL: CGPoint(x: climbFootX, y: climbFootBottom), legR: CGPoint(x: climbFootX, y: climbFootBottom - climbReach)
    )
    /// How a side action (the climb, the flag) comes out from behind the
    /// card and goes back. Every side action has one: the figure never
    /// stands at a side, it only shows there through a route.
    struct Route: Sendable {
        /// Behind the card, ready to reach around the edge.
        let hidden: FigureJoints
        /// From `hidden` into `held`, hands first.
        let entrance: [FigureTimeline.Step]
        /// `entrance` backwards: the body swings in, the hands let go last.
        let exit: [FigureTimeline.Step]
        /// The action's own pose, kept while holding before and after it.
        let held: FigureJoints
    }

    /// The route of `action` at a side; nil = it is not a side action (and
    /// is not played at a side).
    static func route(for action: FigureAction) -> Route? {
        switch action {
        case .climb: climbRoute
        case .flag: flagRoute
        default: nil
        }
    }

    /// The route to leave by from `pose` mid-action (a tap): the climb's in
    /// profile, the flag's when the body is held out sideways; nil = duck.
    static func route(leaving pose: FigureJoints) -> Route? {
        if pose.profile > 0.5 { return climbRoute }
        if pose.lean < -30 { return flagRoute }
        return nil
    }

    static let climbRoute = Route(hidden: climbHidden, entrance: climbEntranceSteps, exit: climbExitSteps, held: climbA)

    /// Behind the card by its edge, upright, leaning toward it, arms down.
    static let flagHidden = rest.with {
        $0.armL = -10; $0.elbowL = -1; $0.armR = 10; $0.elbowR = 1
        $0.lean = 20; $0.tilt = -20; $0.x = 26; $0.y = 8
    }
    /// The upper hand around the edge first, on the flag's upper grip.
    static let flagReachHigh = flagHidden.placing(armR: flagGripTop)
    /// Then the lower hand, on the lower grip.
    static let flagReachLow = flagReachHigh.placing(armL: flagGripBottom)
    /// The flag's entrance from `flagHidden`: upper hand, lower hand, then
    /// the body swings out on them into `flagA`, legs trailing.
    static let flagEntranceSteps: [FigureTimeline.Step] = [
        .init(duration: 0.24, joints: flagReachHigh, easing: .out),
        .init(duration: 0.2, joints: flagReachLow, limbs: LimbPaths(armR: .held)),
        .init(duration: 0.34, joints: flagSwing, limbs: .hands),
        .init(duration: 0.3, joints: flagA, limbs: .hands),
    ]
    static let flagRoute = Route(
        hidden: flagHidden, entrance: flagEntranceSteps,
        exit: FigureTimeline.reversed(flagEntranceSteps, from: flagHidden), held: flagA
    )

    /// Where the climb's hands hold the edge in `climbA`.
    static let climbGripLow = CGPoint(x: sideGripX, y: climbHandTop + climbReach)
    static let climbGripHigh = CGPoint(x: sideGripX, y: climbHandTop)
    /// Behind the card, already turned to it as on the climb: `climbA`
    /// moved left until nothing shows past the edge.
    static let climbHidden = climbA.with { $0.x = 36 }
    /// The first hand around the edge: the low grip, the body still behind.
    static let climbReachLow = climbHidden.placing(armL: climbGripLow)
    /// Then the other hand higher up.
    static let climbReachHigh = climbReachLow.placing(armR: climbGripHigh)
    /// Swinging out on both hands, legs trailing, feet not on the edge yet.
    static let climbSwingOut = climbBody.with {
        $0.x = 52; $0.lean = 14; $0.legL = 20; $0.kneeL = -50; $0.legR = -5; $0.kneeR = -30
    }.placing(armL: climbGripLow, armR: climbGripHigh)
    /// The climb's entrance from `climbHidden`: one hand grips the edge,
    /// the other higher, the body swings out on them and the feet find the
    /// edge — `climbA`. Facing the card all the way (no turn).
    static let climbEntranceSteps: [FigureTimeline.Step] = [
        .init(duration: 0.24, joints: climbReachLow, easing: .out),
        .init(duration: 0.2, joints: climbReachHigh, limbs: LimbPaths(armL: .held)),
        .init(duration: 0.32, joints: climbSwingOut, limbs: .hands),
        .init(duration: 0.26, joints: climbA, limbs: .hands),
    ]
    /// The entrance backwards, from `climbA`: the body swings back in
    /// behind the card, then the hands let go, the upper one first.
    static let climbExitSteps: [FigureTimeline.Step] = FigureTimeline.reversed(climbEntranceSteps, from: climbHidden)

    /// From `climbA` to `climbB`: the high hand and foot hold on (sliding
    /// down the grid as the figure rises), the low ones reach up, off the edge.
    static let climbFromA = LimbPaths(armL: .lifted(5, 0), armR: .held, legL: .held, legR: .lifted(6, 0))
    /// From `climbB` back to `climbA`.
    static let climbFromB = LimbPaths(armL: .held, armR: .lifted(5, 0), legL: .lifted(6, 0), legR: .held)

    // MARK: Top — floor work on the card's top edge (grid y `FigureSkeleton.edgeY`)

    /// Where a hand or foot resting on the top edge sits: its round cap
    /// touches the edge.
    static let groundY = Double(FigureSkeleton.edgeY - FigureSkeleton.limbWidth / 2)

    /// How far one worm cycle carries the figure, grid units: the feet slide
    /// up this much to the hands, then the hands reach this much ahead.
    static let wormStride = 31.5
    /// Where the lying worm's hands and feet rest, grid x (facing right).
    private static let wormHandX = 90.0
    private static let wormFootX = 5.5
    /// In profile, facing right: the run's turn.
    private static let wormSide = rest.with {
        $0.armL = 60; $0.elbowL = -20; $0.armR = 60; $0.elbowR = -20
        $0.legL = -90; $0.kneeL = 5; $0.legR = -90; $0.kneeR = 5; $0.profile = 1
    }
    /// Kneeling sideways on the edge, sitting up, shins flat behind.
    static let wormKneel = wormSide.with {
        $0.armL = 10; $0.elbowL = -30; $0.armR = -5; $0.elbowR = -30
        $0.legL = 0; $0.kneeL = -90; $0.legR = 0; $0.kneeR = -90
        // Knees a hair above the edge: they stay clear of it while the legs stretch out.
        $0.lean = 8; $0.x = -6; $0.y = groundY - FigureSkeleton.thigh - 70 - 1
    }.placing(legL: wormKnees, legR: wormKnees)
    /// Down on one knee: the far knee on the edge, the near foot still
    /// planted in front. Getting down and up goes through it, one leg at a time.
    static let wormHalfKneel = wormKneel.with {
        $0.armL = 14; $0.elbowL = 20; $0.armR = 30; $0.elbowR = 30; $0.lean = 10; $0.legR = 90; $0.kneeR = -90
    }.placing(.legR, at: CGPoint(x: 58, y: groundY), bend: -1)
    /// Standing to one knee (and back): the far foot steps back, the near
    /// one stays.
    static let wormStepBack = LimbPaths(
        legL: LimbPath(lift: CGVector(dx: 0, dy: -4), bend: -1), legR: LimbPath(bend: -1)
    )
    /// One knee to both (and back): the near leg follows.
    static let wormStepIn = LimbPaths(legL: .held, legR: LimbPath(lift: CGVector(dx: 0, dy: -3), bend: -1))
    /// On hands and knees.
    static let wormCrawl = wormKneel.with { $0.lean = 66; $0.elbowL = -10; $0.elbowR = -10; $0.tilt = 0 }
        .placing(armL: CGPoint(x: 74, y: groundY), armR: CGPoint(x: 74, y: groundY))
    /// Shins on the edge behind the knees.
    private static var wormKnees: CGPoint { CGPoint(x: 44 - FigureSkeleton.thigh, y: groundY) }
    /// Lying flat on the edge, head up, arms reaching forward.
    static let wormFlat = wormSide.with { $0.kneeL = -5; $0.kneeR = -5; $0.lean = 90; $0.x = -10; $0.y = 32; $0.tilt = -14 }
        .placing(
            armL: CGPoint(x: wormHandX, y: groundY), armR: CGPoint(x: wormHandX, y: groundY),
            legL: CGPoint(x: wormFootX, y: groundY), legR: CGPoint(x: wormFootX, y: groundY)
        )
    /// The inverted V: hands where they were, feet a stride closer, hips up.
    static let wormArch = wormSide.with { $0.lean = 129; $0.x = 1; $0.y = 3; $0.tilt = -9 }
        .placing(
            armL: CGPoint(x: wormHandX, y: groundY), armR: CGPoint(x: wormHandX, y: groundY),
            legL: CGPoint(x: wormFootX + wormStride, y: groundY), legR: CGPoint(x: wormFootX + wormStride, y: groundY)
        )
    /// Hands and knees to lying flat (and back): the legs swing out behind,
    /// knees clear of the edge, the hands reach forward.
    static let wormStretch = LimbPaths(
        armL: .lifted(0, -5), armR: .lifted(0, -5), legL: .lifted(0, -20), legR: .lifted(0, -20)
    )
    /// Flat to the V: hands hold, feet hop up to them.
    static let wormToArch = LimbPaths(armL: .held, armR: .held, legL: .lifted(0, -4), legR: .lifted(0, -4))
    /// V to flat, travelling a stride: feet hold (sliding back in the grid as
    /// the figure moves on), hands lift and land a stride ahead.
    static let wormToFlat = LimbPaths(armL: .lifted(0, -6), armR: .lifted(0, -6), legL: .held, legR: .held)

    /// The handstand's grips on the top edge.
    private static let handstandGripL = CGPoint(x: 78, y: groundY)
    private static let handstandGripR = CGPoint(x: 62, y: groundY)
    /// Arms straight up, ready to go over.
    static let handstandReach = rest.with { $0.armL = -165; $0.elbowL = -10; $0.armR = 165; $0.elbowR = 10 }
    /// Half a cartwheel: torso flat to the right, hands down on the edge,
    /// the right foot still on it under the body, the left leg swinging over.
    static let handstandCartwheel = rest.with {
        $0.armL = -250; $0.elbowL = -10; $0.armR = 72; $0.elbowR = -30
        $0.legL = -118; $0.kneeL = 6; $0.legR = 0; $0.kneeR = -40
        $0.lean = 90; $0.x = -4; $0.y = 12.5; $0.tilt = -10
    }.placing(armL: handstandGripL, armR: handstandGripR, legR: CGPoint(x: 44, y: groundY))
    /// Stepping out into the cartwheel: feet wide apart on the edge, the
    /// body tipping over to the right, the arms leading it down.
    static let handstandLunge = standing(rest.with {
        $0.armL = -175; $0.elbowL = -8; $0.armR = 160; $0.elbowR = 6; $0.lean = 44; $0.x = -5; $0.tilt = -8
    }, left: 26, right: 50, dip: 4)
    /// Into the lunge (and out of it): the left foot steps out along the
    /// edge, the other stays.
    static let handstandStep = LimbPaths(legL: LimbPath(lift: CGVector(dx: 0, dy: -6), bend: 1), legR: LimbPath(bend: -1))
    /// Onto the hands (and off them): the right foot still planted, the left
    /// leg swings up behind (and back down).
    static let handstandOver = LimbPaths(legR: LimbPath(bend: -1))
    /// Legs kicking over the top.
    static let handstandKick = rest.with {
        $0.armL = -200; $0.elbowL = -5; $0.armR = 120; $0.elbowR = -5
        $0.legL = -168; $0.legR = -112; $0.kneeR = -14; $0.lean = 140; $0.x = 10; $0.y = -8
    }.placing(armL: handstandGripL, armR: handstandGripR)
    /// Upside down on straight arms over the grips, legs up, a little apart.
    static let handstand = rest.with {
        $0.armL = -174; $0.elbowL = -2; $0.armR = 174; $0.elbowR = 2
        $0.legL = -176; $0.legR = -184; $0.lean = 180; $0.x = 20; $0.y = -17
    }.placing(armL: handstandGripL, armR: handstandGripR)
    /// The balance wobble's two ends.
    static let handstandWobbleL = handstand.with { $0.lean = 175; $0.legL = -170; $0.legR = -181 }
        .placing(armL: handstandGripL, armR: handstandGripR)
    static let handstandWobbleR = handstand.with { $0.lean = 185; $0.legL = -179; $0.legR = -190 }
        .placing(armL: handstandGripL, armR: handstandGripR)
    /// `wobble` with only `share` of its tip: the balance settling.
    static func handstandWobble(_ wobble: FigureJoints, _ share: Double) -> FigureJoints {
        handstand.interpolated(to: wobble, share).placing(armL: handstandGripL, armR: handstandGripR)
    }

    /// `pose` lowered so its bent legs still end on the edge like the rest's
    /// (the legs mirror each other; the `L` one sets the drop).
    static func planted(_ pose: FigureJoints) -> FigureJoints {
        func reach(_ leg: Double, _ knee: Double) -> Double {
            let radians = Double.pi / 180
            return FigureSkeleton.thigh * cos(leg * radians) + FigureSkeleton.shin * cos((leg + knee) * radians)
        }
        return pose.with { $0.y = reach(rest.legL, rest.kneeL) - reach(pose.legL, pose.kneeL) }
    }

    /// Where the standing feet are at rest.
    static let footL = FigureSkeleton(rest).end(of: .legL)
    static let footR = FigureSkeleton(rest).end(of: .legR)

    /// `pose` (seen from the front) standing with its feet at `left` and
    /// `right` on the edge (grid x, the rest's own by default) and the hip as
    /// high as the legs allow, less `dip`: the knees give under the weight,
    /// wherever `x` and `lean` have shifted it, and the feet don't move.
    /// `on` one leg only that one is planted, the other keeps its angles.
    static func standing(
        _ pose: FigureJoints, on leg: FigureLimb? = nil, left: Double = footL.x, right: Double = footR.x,
        dip: Double = 0
    ) -> FigureJoints {
        let hips = FigureSkeleton(pose)
        func height(_ hip: CGPoint, _ foot: Double) -> Double {
            let reach = FigureSkeleton.thigh + FigureSkeleton.shin
            return (reach * reach - (foot - hip.x) * (foot - hip.x)).squareRoot()
        }
        let onLeft = leg != .legR, onRight = leg != .legL
        let top = min(
            onLeft ? height(hips.legL[0], left) : .infinity, onRight ? height(hips.legR[0], right) : .infinity
        )
        var planted = pose.with { $0.y = footL.y - top - 70 + dip }
        if onLeft { planted = planted.placing(.legL, at: CGPoint(x: left, y: footL.y), bend: 1) }
        if onRight { planted = planted.placing(.legR, at: CGPoint(x: right, y: footR.y), bend: -1) }
        return planted
    }

    /// Winding up for the celebration's jump: knees bent out, arms swung down.
    static let celebrateCrouch = standing(rest.with {
        $0.armL = -28; $0.elbowL = 18; $0.armR = 28; $0.elbowR = -18
    }, dip: 7)
    /// Standing tall, both arms up in a V: the winner on the podium (the
    /// celebration's hold frame).
    static let celebrateVictory = standing(rest.with {
        $0.armL = -146; $0.elbowL = 10; $0.armR = 146; $0.elbowR = -10
    })
    /// Leaving the ground: the legs stretched out, the arms thrown up.
    static let celebrateTakeoff = celebrateVictory.with {
        $0.armL = -122; $0.elbowL = 8; $0.armR = 122; $0.elbowR = -8
    }
    /// The top of a hop: arms stretched higher, knees tucked a little.
    static let celebrateAir = celebrateVictory.with {
        $0.armL = -156; $0.elbowL = -2; $0.armR = 156; $0.elbowR = 2
        $0.legL = -14; $0.kneeL = 24; $0.legR = 14; $0.kneeR = -24
        $0.y = -13
    }
    /// Touching down, the legs reaching for the edge.
    static let celebrateTouch = standing(celebrateVictory.with {
        $0.armL = -150; $0.elbowL = 4; $0.armR = 150; $0.elbowR = -4
    }, dip: 0.6)
    /// Landing in the V: the knees take the fall, the arms sink after it.
    static let celebrateLand = standing(celebrateVictory.with {
        $0.armL = -132; $0.elbowL = 18; $0.armR = 132; $0.elbowR = -18
    }, dip: 5)
    /// Feet planted on the edge while the knees bend or straighten.
    static let celebratePlant = LimbPaths(legL: LimbPath(bend: 1), legR: LimbPath(bend: -1))

    /// The bottle has popped into the `R` hand, held up in front of the
    /// chest, the head turned to it.
    static let champagneShow = rest.with {
        $0.armR = 25; $0.elbowR = 125; $0.bottle = 1; $0.bottleAngle = 180; $0.tilt = 5
    }
    /// Shaking it hard, the thumb on the mouth: up…
    static let champagneShakeUp = standing(champagneShow.with {
        $0.armR = 2; $0.elbowR = 168; $0.bottleAngle = 160; $0.tilt = 0; $0.lean = -3
    })
    /// …and down.
    static let champagneShakeDown = standing(champagneShow.with {
        $0.armR = 44; $0.elbowR = 86; $0.bottleAngle = 202; $0.tilt = 9; $0.lean = 3
    }, dip: 0.9)
    /// It goes off to the right: the bottle thrust up by the head, tipped to
    /// the right, the other fist up (the champagne's hold frame).
    static let champagneRight = rest.with {
        $0.bottle = 1; $0.bottleAngle = 155; $0.spray = 1
        $0.armL = -132; $0.elbowL = -22; $0.lean = 3; $0.tilt = 5; $0.elbowR = 60
    }.placing(.armR, at: CGPoint(x: 70, y: 42), bend: 1)
    /// Aiming right just before it goes off: pulled in by the shoulder,
    /// the head turned away a little.
    static let champagneAimRight = champagneRight.with { $0.spray = 0; $0.tilt = -3; $0.lean = -2 }
        .placing(.armR, at: CGPoint(x: 63, y: 49), bend: 1)
    /// It goes off to the left: the arm thrust up across the chest, the
    /// other hand on the hip.
    static let champagneLeft = rest.with {
        $0.bottle = 1; $0.bottleAngle = 205; $0.spray = 1
        $0.lean = -3; $0.tilt = -6; $0.armR = -40; $0.elbowR = -90
    }.placing(.armR, at: CGPoint(x: 30, y: 43), bend: -1)
    /// Aiming left just before it goes off.
    static let champagneAimLeft = champagneLeft.with { $0.spray = 0; $0.tilt = 3; $0.lean = 2 }
        .placing(.armR, at: CGPoint(x: 38, y: 50), bend: -1)
    /// The bottle kicking as it goes off: the body thrown back from the
    /// spray, the knees giving, before it steadies into `burst`.
    static func champagneKick(_ burst: FigureJoints) -> FigureJoints {
        let back = burst.bottleAngle < 180 ? -1.0 : 1.0
        return standing(burst.with { $0.lean += 6 * back; $0.tilt += 4 * back }, dip: 0.9)
    }
    /// A swig: the bottle's mouth at the mouth, tipped up.
    static let champagneSwig: FigureJoints = {
        let base = rest.with { $0.bottle = 1; $0.bottleAngle = 300; $0.tilt = 7; $0.elbowR = 100 }
        let head = FigureSkeleton(base).head
        let radians = base.bottleAngle * .pi / 180
        let mouth = CGPoint(x: head.x + 2.5, y: head.y + 3.5)
        let hand = CGPoint(
            x: mouth.x - FigureBottle.mouth * sin(radians), y: mouth.y - FigureBottle.mouth * cos(radians)
        )
        return base.placing(.armR, at: hand, bend: 1)
    }()

    /// Front double biceps: fists by the ears, feet apart (the flex's hold
    /// frame).
    static let flexDoubleBiceps = planted(rest.with {
        $0.armL = -100; $0.elbowL = -86; $0.armR = 100; $0.elbowR = 86
        $0.legL = -13; $0.legR = 13; $0.flex = 1
    })
    /// Most muscular: hunched over bent knees, the fists together in front
    /// of the belly, elbows out.
    static let flexMostMuscular: FigureJoints = {
        let base = planted(rest.with {
            $0.armL = -40; $0.elbowL = 100; $0.armR = 40; $0.elbowR = -100
            $0.legL = -18; $0.kneeL = 26; $0.legR = 18; $0.kneeR = -26; $0.flex = 1.2
        })
        let hip = FigureSkeleton(base).hip
        return base.placing(
            armL: CGPoint(x: hip.x - 2.5, y: hip.y - 9), armR: CGPoint(x: hip.x + 2.5, y: hip.y - 9)
        )
    }()
    /// Side chest, in profile facing right (`facing` -1: left): chest up,
    /// the near arm bent level in front, the far hand on its wrist, the
    /// front foot up on its toes.
    static func flexSideChest(facing: Double) -> FigureJoints {
        let base = planted(rest.with {
            $0.profile = 1; $0.facing = facing; $0.lean = -3; $0.tilt = 4
            $0.armR = 12; $0.elbowR = 84; $0.armL = 30; $0.elbowL = 60
            $0.legL = -8; $0.legR = 16; $0.kneeR = -30; $0.flex = 1.2
        })
        let wrist = FigureSkeleton(base).end(of: .armR), toes = FigureSkeleton(base).end(of: .legR)
        return base.placing(.armL, at: CGPoint(x: wrist.x - 3 * facing, y: wrist.y + 1))
            .placing(.legR, at: CGPoint(x: toes.x, y: footR.y))
    }
    /// One biceps: the left arm up and out, flexed, the right arm straight
    /// down by the side.
    static let flexOneArm = planted(rest.with {
        $0.armL = -110; $0.elbowL = -80; $0.armR = 18; $0.elbowR = 4
        $0.legL = -10; $0.legR = 10; $0.lean = -2; $0.tilt = 2; $0.flex = 1.1
    })
    /// Abdominals and thigh: hands behind the head, elbows up and out, one
    /// leg out in front.
    static let flexAbs: FigureJoints = {
        let base = standing(rest.with {
            $0.armL = -150; $0.elbowL = -110; $0.armR = 150; $0.elbowR = 110; $0.flex = 0.7; $0.tilt = 3
        }, right: 61.5)
        let head = FigureSkeleton(base).head
        return base.placing(
            armL: CGPoint(x: head.x - 8, y: head.y), armR: CGPoint(x: head.x + 8, y: head.y)
        )
    }()
    /// `pose` squeezed hard: the muscles bulge more, the body sinks a hair.
    static func squeezed(_ pose: FigureJoints) -> FigureJoints {
        pose.with { $0.flex += 0.35; $0.tilt += pose.tilt >= 0 ? 2 : -2 }
    }
    /// Between two poses the elbows often bend the other way: the arms drop
    /// by the sides first (as on stage), so they never stick out straight.
    static let flexArmsDown = planted(rest.with {
        $0.armL = -24; $0.elbowL = -6; $0.armR = 24; $0.elbowR = 6; $0.legL = -10; $0.legR = 10
    })

    // MARK: Top - the run's start and stop

    /// Ready to go: turned sideways, sunk into the knees, leaning into it.
    static let runReady = rest.with {
        $0.armL = -34; $0.elbowL = 70; $0.armR = 36; $0.elbowR = 88
        $0.lean = 17; $0.x = 1; $0.y = groundY - 70 - 27; $0.tilt = -4; $0.profile = 1
    }
    .placing(.legL, at: CGPoint(x: 56, y: groundY), bend: -1)
    .placing(.legR, at: CGPoint(x: 43, y: groundY), bend: -1)
    /// Braking: the front foot planted ahead, the body sinking back behind it.
    static let runBrake = rest.with {
        $0.armL = 40; $0.elbowL = 50; $0.armR = 22; $0.elbowR = 60
        $0.lean = -9; $0.x = 4; $0.y = groundY - 70 - 28; $0.tilt = 6; $0.profile = 1
    }
    .placing(.legL, at: CGPoint(x: 48, y: groundY), bend: -1)
    .placing(.legR, at: CGPoint(x: 50 + FigureJoints.edgeRunHalfStride, y: groundY), bend: -1)
    /// A small step of each foot, in profile (the knees bend forward).
    static let runShuffle = LimbPaths(
        legL: LimbPath(lift: CGVector(dx: 0, dy: -3), bend: -1), legR: LimbPath(lift: CGVector(dx: 0, dy: -3), bend: -1)
    )
    /// The front foot holds, the other one catches up.
    static let runPlant = LimbPaths(legL: LimbPath(lift: CGVector(dx: 0, dy: -3), bend: -1), legR: LimbPath(bend: -1))

    // MARK: Top - the nap

    /// A big yawn: both arms stretched up, feet a little apart, the head back.
    static let napYawn = rest.with {
        $0.armL = -160; $0.elbowL = -15; $0.armR = 160; $0.elbowR = 15; $0.legL = -7; $0.legR = 7; $0.tilt = 7
    }
    /// Where the sleeping hands rest: the near one under the head (a
    /// pillow), the far one on the edge by the hip.
    static let napPillow = CGPoint(x: 79, y: 102.5)
    static let napHand = CGPoint(x: 40, y: 102)
    /// Lying on its side along the edge in profile (facing right, like the
    /// worm's kneel it gets up from), knees a little bent, the head on the
    /// near hand; `lean` and `tilt` breathe.
    static func napLying(lean: Double, tilt: Double) -> FigureJoints {
        rest.with {
            $0.armL = 45; $0.elbowL = 10; $0.armR = 220; $0.elbowR = -100
            $0.legL = -95; $0.kneeL = 9; $0.legR = -100; $0.kneeR = 15
            $0.lean = lean; $0.tilt = tilt; $0.profile = 1; $0.x = -6; $0.y = 32
        }.placingNearest(.armL, at: napHand).placingNearest(.armR, at: napPillow)
    }
    /// Asleep (the nap's hold frame).
    static let napAsleep = napLying(lean: 90, tilt: -14)
    /// Breathing in and out: the chest rises and falls, the head with it.
    static let napInhale = napLying(lean: 87.5, tilt: -15)
    static let napExhale = napLying(lean: 90.5, tilt: -13)
    /// Startled awake: the head jerks up off the hand.
    static let napStartle = napLying(lean: 84, tilt: -32)
    /// Kneeling to lying (and back): the hands go down onto (or come off)
    /// their spots on the edge in a straight line (the legs swing out by
    /// their angles, the feet brushing the edge).
    static let napHands = LimbPaths(armL: .natural, armR: .natural)
    /// Lowering itself onto the side (and pushing up again): the weight on
    /// the near arm, the legs sliding out along the edge.
    static let napProp = wormCrawl.with { $0.lean = 58; $0.x = -7; $0.y += 3; $0.tilt = -6 }
        .placing(.armR, at: CGPoint(x: 73, y: groundY), bend: 1)
        .placing(.armL, at: CGPoint(x: 62, y: groundY), bend: 1)
        .placing(.legL, at: CGPoint(x: 13, y: groundY), bend: -1)
        .placing(.legR, at: CGPoint(x: 13, y: groundY), bend: -1)

    /// `napHands` with the feet sliding along the edge too.
    static let napLower = LimbPaths(armL: .natural, armR: .natural, legL: .natural, legR: .natural)

    // MARK: Top - the slip (its hang and climb back are the climb entrance's)

    /// A step in profile, facing right, the back foot pushing off.
    static let slipStep = rest.with {
        $0.armL = 30; $0.elbowL = 40; $0.armR = -28; $0.elbowR = 40
        $0.legL = -20; $0.kneeL = -18; $0.legR = 24; $0.kneeR = -12; $0.lean = 6; $0.profile = 1
    }
    /// The front foot shoots forward, the arms fly up, the body tips back.
    static let slipKick = rest.with {
        $0.armL = 118; $0.elbowL = 35; $0.armR = 150; $0.elbowR = 20
        $0.legL = 28; $0.kneeL = -32; $0.legR = 78; $0.kneeR = -6
        $0.lean = -24; $0.y = -3; $0.tilt = -14; $0.profile = 1
    }
    /// Falling back, both feet off the edge, the arms reaching back for it.
    static let slipTip = rest.with {
        $0.armL = 150; $0.elbowL = 20; $0.armR = 175; $0.elbowR = 10
        $0.legL = 70; $0.kneeL = -22; $0.legR = 96; $0.kneeR = 0
        $0.lean = -55; $0.y = 9.7; $0.tilt = -8; $0.profile = 1
    }
    /// Caught: hanging behind the card by both hands on the edge, still in
    /// profile (the climb entrance's hang).
    static let slipCaught = FigureTimeline.climbHang.with { $0.profile = 1 }
    /// The catch sags on the arms.
    static let slipSag = FigureTimeline.climbHang.with { $0.y = 65 + FigureTimeline.behind; $0.tilt = 4; $0.profile = 1 }
    /// Hanging from the front, dipping before it pulls up.
    static let slipDip = FigureTimeline.climbHang.with { $0.y = 65 + FigureTimeline.behind }
    /// Pulled up, the head over the edge, looking around (the slip's hold
    /// frame: to the left).
    static let slipLookLeft = FigureTimeline.climbPulled.with { $0.tilt = -9 }
    static let slipLookRight = FigureTimeline.climbPulled.with { $0.tilt = 7 }
    /// Wiping the brow: the near hand across the forehead, from its side
    /// to the other.
    static let slipWipeIn = rest.with { $0.tilt = -4 }.placingNearest(.armR, at: CGPoint(x: 58, y: 30))
    static let slipWipeOut = rest.with { $0.tilt = -6 }.placingNearest(.armR, at: CGPoint(x: 44, y: 27))
    /// The wiping hand moves in a straight line, the elbow staying out.
    static let slipWipe = LimbPaths(armR: .natural)
}

/// One played sequence: optional entrance, then the action, ending at rest.
/// Pure data — sampled by time, so it is testable without a view.
struct FigureTimeline: Equatable, Sendable {
    enum Easing: Equatable, Sendable {
        /// Smoothstep `u²(3−2u)`.
        case inOut
        /// Back-out with a small overshoot (the entrance spring).
        case out
        /// Accelerating cubic — ducking behind the card.
        case `in`
        /// Straight blend — densely sampled cycles (the run).
        case linear
        /// `out` played backwards: a small dip, then accelerating away.
        case backIn
        /// `in` played backwards: fast start, settling.
        case outCubic
        /// Accelerating quadratic `u²`: a fall.
        case quadIn
        /// `quadIn` played backwards: fast start, settling (a yawn, a kick).
        case quadOut

        /// The same segment played backwards (an exit from an entrance).
        var reversed: Easing {
            switch self {
            case .inOut: .inOut
            case .linear: .linear
            case .out: .backIn
            case .backIn: .out
            case .in: .outCubic
            case .outCubic: .in
            case .quadIn: .quadOut
            case .quadOut: .quadIn
            }
        }
    }

    struct Keyframe: Equatable, Sendable {
        /// Absolute time from the start, seconds.
        var time: Double
        var joints: FigureJoints
        /// Easing of the segment that ends at this keyframe.
        var easing: Easing
        /// Hands and feet the segment ending here places by IK instead of
        /// blending their angles (grips, planted feet, reaches).
        var limbs: LimbPaths = .none
        /// How far the figure travels along the edge over the segment ending
        /// here, grid units (`walkDistance`).
        var travel: Double = 0
        /// The figure moves on through this keyframe instead of stopping in
        /// it (`FigureMotionCurve`).
        var flows = false
        /// The segment ending here is in the air: the body rises and falls
        /// under gravity.
        var flight = false
        /// Every joint's speed at this keyframe, per second; nil = it stops.
        /// Filled in by `FigureMotionCurve.resolved`.
        var velocity: FigureJoints?
    }

    /// One segment of a built-in sequence (an entrance, an exit): its length
    /// at tempo 1, the pose it ends in, its easing and the limbs it places.
    struct Step: Equatable, Sendable {
        var duration: Double
        var joints: FigureJoints
        var easing: Easing = .inOut
        var limbs: LimbPaths = .none
        /// Moves on through `joints` into the next step (`Keyframe.flows`).
        var flows = false
    }

    let keyframes: [Keyframe]
    /// Reduce Motion: the figure fades in (0.2 s) instead of moving.
    let fadesIn: Bool
    /// When the figure is fully hidden behind the card mid-sequence (it ducked
    /// to move elsewhere), the time to jump to the new spot; nil = it stays.
    let relocatesAt: Double?

    /// While the figure travels along the edge (the run, the worm walk, the
    /// climb), seconds from the start; nil = it stays put.
    let walkWindow: ClosedRange<Double>?

    /// How far the figure travels, grid units, when its limbs set the
    /// distance (keyframe `travel`: the worm walk, the climb) — the stage
    /// moves it exactly this far so held hands and feet don't skate; nil =
    /// the stage picks the target (no action does now).
    let walkDistance: Double?

    /// Set when the sequence ends hidden behind the card (`FigureVariation.exit`):
    /// how long it stays there before the next cycle, seconds.
    let hiddenPause: Double?

    /// The action's signature frame, seconds from the start: where a pinned
    /// figure (`FigurePin`) freezes — the arm up of the wave, the balance of
    /// the handstand, the flag held out. nil under Reduce Motion (it only
    /// stands) and for the travelling actions (the climb, the worm walk, the
    /// run).
    let holdTime: Double?

    /// While the champagne sprays (`FigureJoints.spray` above 0), seconds
    /// from the start; nil = it never does. Drops still fly for
    /// `ChampagneSpray.life` after it.
    let sprayWindow: ClosedRange<Double>?
    /// When the champagne goes off (a burst at each, a cork at the first),
    /// seconds from the start, inside `sprayWindow`; empty = never.
    let sprayBursts: [Double]
    /// While the nap sleeps, seconds from the start: Z glyphs rise beside
    /// the head (`SnoozeZs`), fading out for `SnoozeZs.fadeOut` after it;
    /// nil = it never does.
    let snoozeWindow: ClosedRange<Double>?

    /// How far below the rig's own ground line (grid y 84) the card's edge
    /// sits for the peeking figure (`FigureSkeleton.edgeY`): poses "behind
    /// the card" are this much lower, so the standing feet end on the edge.
    static let behind = Double(FigureSkeleton.edgeY - FigureSkeleton.gridSize.height)

    /// Ducking behind the card before moving to a new spot, seconds.
    static let duckDuration = 0.24

    /// Length of each entrance at tempo 1, seconds.
    static func entranceDuration(_ entrance: FigureEntrance) -> Double {
        switch entrance {
        case .climb: 1.4
        case .spring: 0.66
        }
    }

    var duration: Double { keyframes.last?.time ?? 0 }

    /// The resting pose every timeline settles into.
    var final: FigureJoints { keyframes.last?.joints ?? .rest }

    /// - Parameters:
    ///   - entrance: how it comes out from behind the card first; nil = it
    ///     is already standing.
    ///   - edge: the anchor's edge it plays at; `entrance` only picks the
    ///     top's entrance, the other edges have their own (`entranceSteps`).
    ///   - relocating: duck behind the card first, then come out elsewhere
    ///     (`relocatesAt`) with `entrance` (spring when nil) and play.
    ///   - previousEdge: the edge it ducks from when relocating (default `edge`).
    ///   - previousPose: the pose it ducks from when relocating (default the
    ///     previous edge's rest); mid-climb or mid-flag at a side it leaves
    ///     the way that action does (`FigureEdgePoses.route(leaving:)`).
    ///     At a side without an action (`.rest`), the pose it is in: it
    ///     leaves from there its own way (a run cut short).
    ///   - tempo: playback speed (`FigureStyle.tempo`); every time scales by 1/tempo.
    ///   - variation: holds, repeat count and exit of a looped cycle.
    ///
    /// A side plays only the flag and the climb, and only through their
    /// route (`FigureEdgePoses.Route`): out its own way (or, with no
    /// entrance, already in the action's held pose), and back its own way
    /// (or, with no exit, ending in the held pose). Any other action at a
    /// side, and a side action at another edge, is `.rest`; a side's rest
    /// stays behind the card (`restPose`), so the figure never stands there.
    init(
        action requested: FigureAction, entrance: FigureEntrance?, reduceMotion: Bool, edge: FigureEdge = .top,
        relocating: Bool = false, from previousEdge: FigureEdge? = nil, pose previousPose: FigureJoints? = nil,
        tempo: Double = 1, variation: FigureVariation = .standard
    ) {
        let speed = tempo * variation.tempoScale
        let pace = speed.isFinite ? max(speed, 0.1) : 1
        var frames: [Keyframe] = []
        var time = 0.0
        func at(
            _ dt: Double, _ joints: FigureJoints, _ easing: Easing = .inOut,
            limbs: LimbPaths = .none, travel: Double = 0, flows: Bool = false, flight: Bool = false
        ) {
            time += dt / pace
            frames.append(Keyframe(
                time: time, joints: joints, easing: easing, limbs: limbs, travel: travel, flows: flows, flight: flight
            ))
        }
        func play(_ steps: [Step]) {
            for step in steps { at(step.duration, step.joints, step.easing, limbs: step.limbs, flows: step.flows) }
        }
        let rest = Self.restPose(edge)
        let poses = FigureEdgePoses.self
        // The flag and the climb play only at a side, and only they do.
        let route = edge.isSide ? poses.route(for: requested) : nil
        let action = edge.isSide == (poses.route(for: requested) != nil) ? requested : .rest
        let repeats = variation.repeats ?? Self.canvasRepeats(action)
        var walk: ClosedRange<Double>?
        var signature: Double?
        var spray: ClosedRange<Double>?
        var bursts: [Double] = []
        var snooze: ClosedRange<Double>?

        if reduceMotion {
            frames.append(Keyframe(time: 0, joints: rest, easing: .inOut))
            // A fixed crossfade, independent of tempo.
            frames.append(Keyframe(time: entrance != nil ? 0.2 : 0.01, joints: rest, easing: .inOut))
            keyframes = frames
            fadesIn = entrance != nil
            relocatesAt = nil
            walkWindow = nil
            walkDistance = nil
            hiddenPause = nil
            holdTime = nil
            sprayWindow = nil
            sprayBursts = []
            snoozeWindow = nil
            return
        }

        let comesOut = relocating ? (entrance ?? .spring) : entrance
        // The pose the action starts in once out and ends in before going
        // back: the edge's rest, or at a side the action's own held pose
        // (the side climb and flag come out and go back their own way,
        // hands first, straight into and out of the action). At a side
        // without an action: mid-flag or mid-climb where it already is (a
        // run cut short leaves from there), else behind the card.
        let stance: FigureJoints = if let route {
            route.held
        } else if edge.isSide, !relocating, comesOut == nil,
                  let pose = previousPose, poses.route(leaving: pose) != nil {
            pose
        } else {
            rest
        }
        let hidden = comesOut.map { route?.hidden ?? Self.hiddenPose($0, edge: edge) } ?? stance
        func hold(_ seconds: Double, _ pose: FigureJoints) {
            guard seconds > 0 else { return }
            time += seconds
            frames.append(Keyframe(time: time, joints: pose, easing: .inOut))
        }
        if relocating {
            let before = previousEdge ?? edge
            let start = previousPose ?? Self.restPose(before)
            frames.append(Keyframe(time: 0, joints: start, easing: .inOut))
            if before.isSide, let leaving = poses.route(leaving: start) {
                // Mid-climb or mid-flag: back around the edge, hands last —
                // quicker than the action's own exit.
                for step in leaving.exit {
                    at(step.duration * 0.6, step.joints, step.easing, limbs: step.limbs, flows: step.flows)
                }
            } else {
                at(Self.duckDuration, Self.duckPose(before), .in, limbs: before == .bottom ? FigureEdgePoses.hangGrips : .none)
            }
            relocatesAt = time
            // Jump straight to the new edge's hidden pose: poses of one edge
            // may show at another.
            frames.append(Keyframe(time: time, joints: hidden, easing: .inOut))
            at(0.12, hidden)
        } else {
            frames.append(Keyframe(time: 0, joints: hidden, easing: .inOut))
            relocatesAt = nil
        }
        if let comesOut { play(route?.entrance ?? Self.entranceSteps(comesOut, edge: edge)) }
        hold(variation.holdBefore, stance)

        switch action {
        case .rest:
            // A nod; a side has no rest out from behind the card, nothing to play.
            for _ in 0..<(edge.isSide ? 0 : repeats) {
                if edge == .bottom {
                    at(0.2, poses.hangSag, limbs: poses.hangGrips)
                    at(0.28, rest, limbs: poses.hangGrips)
                } else {
                    at(0.2, rest.with { $0.tilt = 9 })
                    at(0.28, rest)
                }
            }
            signature = time
        case .swing:
            // A push with the legs, then a pendulum: down through the bottom
            // of the arc at full speed, slowing toward the ends, dying down.
            func swing(_ dt: Double, _ pose: FigureJoints, flows: Bool = true) {
                at(dt, pose, limbs: poses.hangGrips, flows: flows)
            }
            swing(0.3, poses.swingPush)
            swing(0.24, poses.swingThroughRight)
            swing(0.32, poses.swingRight)
            for round in 0..<repeats {
                swing(0.32, poses.swingThroughLeft)
                swing(0.32, poses.swingLeft)
                if round == 0 { signature = time }
                swing(0.32, poses.swingThroughRight)
                swing(0.32, poses.swingRight)
            }
            swing(0.32, poses.swingThroughLeft)
            swing(0.26, poses.swingFade)
            swing(0.4, rest, flows: false)
        case .pullUp:
            // Hangs its full weight for a moment, then one long pull that
            // gets slower toward the top, and a controlled way down.
            for round in 0..<repeats {
                at(0.16, poses.pullDead, limbs: poses.hangGrips, flows: true)
                at(0.2, poses.pullMid, limbs: poses.hangGrips, flows: true)
                at(0.3, poses.pullTop, limbs: poses.hangGrips)
                if round == 0 { signature = time }
                at(0.14, poses.pullTop, limbs: poses.hangGrips)
                at(0.42, rest, limbs: poses.hangGrips)
            }
        case .flag:
            // Held out flat from `flagA` on, legs scissoring.
            signature = time
            for _ in 0..<repeats {
                at(0.22, poses.flagB, limbs: .hands)
                at(0.22, poses.flagA, limbs: .hands)
            }
        case .climb:
            // From `climbA`, hand over hand: each half-cycle rises one reach.
            for _ in 0..<repeats {
                at(0.36, poses.climbB, limbs: poses.climbFromA, travel: poses.climbReach)
                at(0.36, poses.climbA, limbs: poses.climbFromB, travel: poses.climbReach)
            }
        case .wave:
            // The weight goes onto the far leg, the elbow leads the arm up and
            // the forearm swings after it; on the way down it trails again.
            let up = poses.standing(rest.with {
                $0.armL = -8; $0.elbowL = 4; $0.armR = 148; $0.elbowR = -18; $0.tilt = -7; $0.x = -0.6; $0.lean = -2
            })
            let lift = poses.standing(rest.with {
                $0.armL = -24; $0.elbowL = 44; $0.armR = 98; $0.elbowR = -78; $0.tilt = -2; $0.x = -0.4
            })
            let lower = up.with { $0.armL = -22; $0.elbowL = 40; $0.armR = 92; $0.elbowR = 34; $0.tilt = -3 }
            at(0.16, lift, limbs: poses.celebratePlant, flows: true)
            at(0.16, up, limbs: poses.celebratePlant, flows: true)
            signature = time
            for _ in 0..<repeats {
                at(0.2, up.with { $0.elbowR = 24; $0.armR = 144; $0.lean = -3 }, limbs: poses.celebratePlant)
                at(0.2, up.with { $0.elbowR = -34; $0.armR = 151; $0.lean = -1 }, limbs: poses.celebratePlant)
            }
            at(0.14, up, limbs: poses.celebratePlant, flows: true)
            at(0.17, lower, limbs: poses.celebratePlant, flows: true)
            at(0.27, rest, limbs: poses.celebratePlant)
        case .jumpingJacks:
            // Two small jumps per jack: off the ground with straight legs, a
            // real flight, and the knees taking each landing while the arms
            // carry on to the end of their swing.
            func jack(_ arm: Double, _ elbow: Double, stance: Double, dip: Double = 0) -> FigureJoints {
                poses.standing(rest.with {
                    $0.armL = -arm; $0.elbowL = -elbow; $0.armR = arm; $0.elbowR = elbow
                }, left: 50 - stance, right: 50 + stance, dip: dip)
            }
            let narrow = 50 - poses.footL.x, wide = 15.0
            func jump(from off: FigureJoints, to touch: FigureJoints, landing: FigureJoints) {
                at(0.08, off, limbs: poses.celebratePlant, flows: true)
                at(0.09, off.interpolated(to: touch, 0.5).with { $0.y = -4.5 }, flows: true, flight: true)
                at(0.1, touch, flows: true, flight: true)
                at(0.09, landing, limbs: poses.celebratePlant, flows: true)
            }
            let closed = jack(12, 4, stance: narrow, dip: 3.2)
            at(0.2, closed, limbs: poses.celebratePlant, flows: true)
            for round in 0..<repeats {
                jump(from: jack(38, 0, stance: narrow), to: jack(122, 4, stance: wide), landing: jack(150, 22, stance: wide, dip: 1.6))
                if round == 0 { signature = time }
                jump(from: jack(134, 10, stance: wide), to: jack(52, 0, stance: narrow), landing: closed)
            }
            at(0.34, rest, limbs: poses.celebratePlant)
        case .sideStretch:
            // The hips go out to the other side, so the weight stays over the
            // planted feet; each bend sinks a little deeper while it holds.
            let up = poses.standing(rest.with {
                $0.armL = -150; $0.elbowL = -22; $0.armR = 150; $0.elbowR = 22
            })
            func bend(_ lean: Double) -> FigureJoints {
                poses.standing(up.with {
                    if lean < 0 {
                        $0.armL = -63; $0.elbowL = 90; $0.armR = 147; $0.elbowR = 65
                    } else {
                        $0.armL = -147; $0.elbowL = -65; $0.armR = 63; $0.elbowR = -90
                    }
                    $0.lean = lean; $0.tilt = lean * 0.66; $0.x = -lean * 0.1
                })
            }
            func stretch(_ dt: Double, _ pose: FigureJoints, flows: Bool = false) {
                at(dt, pose, limbs: poses.celebratePlant, flows: flows)
            }
            stretch(0.35, up, flows: true)
            for round in 0..<repeats {
                if round > 0 { stretch(0.45, up, flows: true) }
                stretch(0.55, bend(-18), flows: true)
                if round == 0 { signature = time }
                stretch(0.45, bend(-22))
                stretch(0.45, up, flows: true)
                stretch(0.55, bend(18), flows: true)
                stretch(0.45, bend(22))
            }
            stretch(0.4, up, flows: true)
            stretch(0.42, rest)
        case .march:
            // Front view: a raised knee pokes out sideways above the edge,
            // the opposite fist pumps up. The weight goes over the standing
            // foot, which stays planted; both knees give as it changes feet.
            let neutral = poses.standing(rest.with {
                $0.armL = -12; $0.elbowL = -4; $0.armR = 12; $0.elbowR = 4
            }, dip: 0.4)
            let leftUp = poses.standing(neutral.with {
                $0.armR = 25; $0.elbowR = 95; $0.armL = -20; $0.elbowL = -6
                $0.x = 2.4; $0.lean = -2; $0.tilt = 4; $0.legL = -60; $0.kneeL = 60
            }, on: .legR)
            let rightUp = poses.standing(neutral.with {
                $0.armL = -25; $0.elbowL = -95; $0.armR = 20; $0.elbowR = 6
                $0.x = -2.4; $0.lean = 2; $0.tilt = -4; $0.legR = 60; $0.kneeR = -60
            }, on: .legL)
            let onRight = LimbPaths(legR: LimbPath(bend: -1)), onLeft = LimbPaths(legL: LimbPath(bend: 1))
            at(0.25, neutral, limbs: poses.celebratePlant, flows: true)
            for round in 0..<repeats {
                at(0.23, leftUp, limbs: onRight)
                if round == 0 { signature = time }
                at(0.17, neutral, limbs: onRight, flows: true)
                at(0.23, rightUp, limbs: onLeft)
                at(0.17, neutral, limbs: onLeft, flows: true)
            }
            at(0.3, rest, limbs: poses.celebratePlant)
        case .wormWalk:
            // Turn sideways and kneel, hands down, lie flat; then per cycle
            // the feet hop up to the hands (hips up) and the hands reach a
            // stride ahead (flat again) — only that half travels. Push up
            // onto hands and knees, kneel, stand.
            at(0.32, poses.wormHalfKneel, limbs: poses.wormStepBack, flows: true)
            at(0.2, poses.wormKneel, limbs: poses.wormStepIn, flows: true)
            at(0.28, poses.wormCrawl, limbs: .feet, flows: true)
            at(0.4, poses.wormFlat, limbs: poses.wormStretch)
            for _ in 0..<repeats {
                at(0.38, poses.wormArch, limbs: poses.wormToArch)
                at(0.38, poses.wormFlat, limbs: poses.wormToFlat, travel: poses.wormStride)
            }
            at(0.4, poses.wormCrawl, limbs: poses.wormStretch, flows: true)
            at(0.28, poses.wormKneel, limbs: .feet, flows: true)
            at(0.2, poses.wormHalfKneel, limbs: poses.wormStepIn, flows: true)
            at(0.32, rest, limbs: poses.wormStepBack)
        case .handstand:
            // Arms up, a step out into half a cartwheel onto the hands, the
            // legs over into the handstand in one go. It tips past the
            // balance and back, less each time, and comes down the same way.
            at(0.3, poses.handstandReach, flows: true)
            at(0.26, poses.handstandLunge, limbs: poses.handstandStep, flows: true)
            at(0.24, poses.handstandCartwheel, limbs: poses.handstandOver, flows: true)
            at(0.24, poses.handstandKick, limbs: .hands, flows: true)
            at(0.3, poses.handstand, limbs: .hands, flows: true)
            signature = time
            for round in 0..<repeats {
                let share = 1 / Double(round + 1)
                at(0.32, poses.handstandWobble(poses.handstandWobbleR, share), limbs: .hands)
                at(0.32, poses.handstandWobble(poses.handstandWobbleL, share * 0.7), limbs: .hands)
            }
            at(0.3, poses.handstand, limbs: .hands)
            at(0.32, poses.handstandKick, limbs: .hands, flows: true)
            at(0.24, poses.handstandCartwheel, limbs: .hands, flows: true)
            at(0.24, poses.handstandLunge, limbs: poses.handstandOver, flows: true)
            at(0.3, poses.handstandReach, limbs: poses.handstandStep, flows: true)
            at(0.36, rest)
        case .run:
            // Turn sideways and sink into the knees, off into the first
            // stride, run `repeats` cycles (sampled densely, linear in
            // between), brake on the front foot and turn back to the front.
            // Every sample carries its share of the stride, so the figure
            // moves exactly as far as its planted feet push it back; the
            // pace picks up over the first step and drops in the last.
            at(0.22, poses.runReady, limbs: poses.runShuffle, flows: true)
            at(0.16, FigureJoints.edgeRun(phase: 0), limbs: poses.runShuffle)
            let runStart = time
            let samples = Self.runSamplesPerCycle
            for i in 1...(repeats * samples) {
                let phase = Double(i) / Double(samples)
                let pace = FigureJoints.edgeRunPace(phase: phase - 0.5 / Double(samples), of: Double(repeats))
                at(
                    FigureJoints.runCycle / Double(samples) / pace, FigureJoints.edgeRun(phase: phase),
                    .linear, travel: FigureJoints.edgeRunStride / Double(samples)
                )
            }
            walk = runStart...time
            at(0.17, poses.runBrake, .quadOut, limbs: poses.runPlant)
            at(0.34, rest, limbs: poses.runShuffle)
        case .celebrate:
            // Crouch, spring up into the V and hop on the spot, landing with
            // the knees giving; then stand tall in the V (the podium), nod
            // side to side and bring the arms down.
            at(0.26, poses.celebrateCrouch, limbs: poses.celebratePlant, flows: true)
            for _ in 0..<repeats {
                at(0.1, poses.celebrateTakeoff, limbs: poses.celebratePlant, flows: true)
                at(0.16, poses.celebrateAir, flows: true, flight: true)
                at(0.15, poses.celebrateTouch, flows: true, flight: true)
                at(0.11, poses.celebrateLand, limbs: poses.celebratePlant, flows: true)
            }
            at(0.22, poses.celebrateVictory, limbs: poses.celebratePlant)
            signature = time
            at(0.28, poses.celebrateVictory.with { $0.tilt = -8 })
            at(0.28, poses.celebrateVictory.with { $0.tilt = 8 })
            at(0.2, poses.celebrateVictory, flows: true)
            at(0.42, rest, limbs: poses.celebratePlant)
        case .champagne:
            // The bottle pops into the hand. Per repeat it is shaken hard and
            // goes off to the right (a cork, a burst, the spray dying down),
            // then shaken again and goes off to the left. A swig, and it is
            // gone.
            at(0.34, poses.champagneShow, .out)
            at(0.12, poses.champagneShow)
            var sprayStart: Double?
            for _ in 0..<repeats {
                for (aim, burst) in [
                    (poses.champagneAimRight, poses.champagneRight), (poses.champagneAimLeft, poses.champagneLeft),
                ] {
                    for _ in 0..<3 {
                        at(0.075, poses.champagneShakeUp, limbs: poses.celebratePlant)
                        at(0.075, poses.champagneShakeDown, limbs: poses.celebratePlant)
                    }
                    at(0.2, aim, limbs: poses.celebratePlant)
                    if sprayStart == nil { sprayStart = time }
                    at(0.09, poses.champagneKick(burst), .out, limbs: poses.celebratePlant)
                    bursts.append(time)
                    at(0.3, burst, limbs: poses.celebratePlant)
                    if signature == nil { signature = time }
                    at(0.35, burst.with { $0.spray = 0.4 })
                    at(0.3, burst.with { $0.spray = 0 })
                    spray = (sprayStart ?? time)...time
                    at(0.24, poses.champagneShow)
                }
            }
            at(0.36, poses.champagneSwig)
            at(0.42, poses.champagneSwig.with { $0.tilt = 11 })
            at(0.45, rest)
        case .flex:
            // Into a front double biceps, then through the bodybuilder's
            // poses, each hit and squeezed: most muscular, a side chest
            // (turned right, the left on a second round), one biceps up,
            // abs and thigh. A last double biceps and the arms come down.
            // Each pose is hit from the arms down. Facing left, the arms
            // down are seen mirrored (the same drawing), so turning never
            // squashes the figure flat.
            // Between two stances the feet step, one at a time: the left one
            // with the arms going down, the other one into the pose.
            var facing = 1.0
            var feet = (left: Double(poses.footL.x), right: Double(poses.footR.x))
            func step(_ limb: FigureLimb) -> LimbPaths {
                func path(_ leg: FigureLimb, _ bend: Double) -> LimbPath {
                    LimbPath(lift: CGVector(dx: 0, dy: leg == limb ? -2.4 : 0), bend: bend)
                }
                return LimbPaths(legL: path(.legL, 1), legR: path(.legR, -1))
            }
            func hit(_ pose: FigureJoints, first: Bool = false) {
                let end = FigureSkeleton(pose)
                let turns = pose.facing != facing
                // Seen the other way round the limbs swap names.
                if turns { feet = (left: feet.right, right: feet.left) }
                feet.left = end.end(of: .legL).x
                let mirrored = pose.facing < 0
                let down = poses.standing(
                    poses.flexArmsDown, left: mirrored ? feet.right : feet.left, right: mirrored ? feet.left : feet.right,
                    dip: 1.4
                )
                at(first ? 0.2 : 0.16, facing < 0 ? down.flippedFacing : down, limbs: step(turns ? .legR : .legL))
                if turns {
                    facing = pose.facing
                    at(0, mirrored ? down.flippedFacing : down)
                }
                at(0.3, pose, .out, limbs: step(.legR))
                feet.right = end.end(of: .legR).x
                if first { signature = time }
                at(0.14, poses.squeezed(pose))
                at(0.28, poses.squeezed(pose))
            }
            hit(poses.flexDoubleBiceps, first: true)
            for round in 0..<repeats {
                hit(poses.flexMostMuscular)
                hit(poses.flexSideChest(facing: round.isMultiple(of: 2) ? 1 : -1))
                hit(poses.flexOneArm)
                hit(poses.flexAbs)
            }
            hit(poses.flexDoubleBiceps)
            at(0.2, poses.standing(poses.flexArmsDown, right: feet.right), limbs: step(.legL))
            at(0.3, rest, limbs: step(.legR))
        case .nap:
            // A big yawn (the head rolling back and over), down to kneel the
            // worm's way, then onto its side along the edge. Asleep, it
            // breathes slowly while Z glyphs rise; startles awake, kneels,
            // stands up and shakes the head.
            at(0.45, poses.napYawn, .quadOut)
            at(0.5, poses.napYawn.with { $0.tilt = -6 })
            at(0.4, rest)
            at(0.36, poses.wormHalfKneel, limbs: poses.wormStepBack, flows: true)
            at(0.24, poses.wormKneel, limbs: poses.wormStepIn, flows: true)
            at(0.3, poses.napProp, limbs: poses.napLower, flows: true)
            at(0.42, poses.napAsleep, limbs: poses.napLower)
            let asleep = time
            for round in 0..<repeats {
                at(1.1, poses.napInhale, limbs: .hands)
                at(1.3, poses.napExhale, limbs: .hands)
                if round == 0 { signature = time }
            }
            snooze = asleep...time
            at(0.09, poses.napStartle, .quadOut, limbs: .hands)
            at(0.4, poses.napStartle)
            at(0.34, poses.napProp, limbs: poses.napLower, flows: true)
            at(0.28, poses.wormKneel, limbs: poses.napLower, flows: true)
            at(0.22, poses.wormHalfKneel, limbs: poses.wormStepIn, flows: true)
            at(0.36, rest, limbs: poses.wormStepBack)
            at(0.15, rest.with { $0.tilt = 9 })
            at(0.15, rest.with { $0.tilt = -9 })
            at(0.18, rest)
        case .slip:
            // A step, the foot shoots forward and it falls back behind the
            // card; the hands catch the edge (a sag, a rebound) and it
            // turns to the front while hidden. A dip, a pull-up and a look
            // around over the edge, then up like the climb's entrance; a
            // moment, and a wipe of the brow.
            at(0.36, poses.slipStep, flows: true)
            at(0.14, poses.slipKick, flows: true)
            at(0.12, poses.slipTip, flows: true, flight: true)
            at(0.2, poses.slipCaught, flight: true)
            at(0.09, poses.slipSag, .quadOut)
            at(0.16, poses.slipCaught)
            at(0.35, Self.climbHang)
            at(0.3, Self.climbHang)
            at(0.12, poses.slipDip)
            at(0.38, Self.climbPulled)
            at(0.15, Self.climbPulled)
            for round in 0..<repeats {
                at(0.2, poses.slipLookLeft)
                if round == 0 { signature = time }
                at(0.25, poses.slipLookRight)
            }
            at(0.18, Self.climbPulled, flows: true)
            play(Self.climbUpSteps)
            at(0.25, rest)
            at(0.28, poses.slipWipeIn, limbs: poses.slipWipe)
            at(0.22, poses.slipWipeOut, limbs: poses.slipWipe)
            at(0.35, rest, limbs: poses.slipWipe)
        }
        if let exit = variation.exit {
            hold(variation.holdAfter, stance)
            // A side goes back the way of the action it is in (none = already hidden).
            play(edge.isSide ? (route ?? poses.route(leaving: stance))?.exit ?? [] : Self.exitSteps(exit, edge: edge))
            hiddenPause = variation.hiddenPause
        } else {
            hiddenPause = nil
        }
        keyframes = FigureMotionCurve.resolved(frames)
        fadesIn = false
        // Travel set by the limbs: the window spans its segments.
        let travelled = frames.indices.filter { frames[$0].travel > 0 }
        if let first = travelled.first, let last = travelled.last, first > 0 {
            walk = frames[first - 1].time...frames[last].time
            walkDistance = travelled.reduce(0) { $0 + frames[$1].travel }
        } else {
            walkDistance = nil
        }
        walkWindow = walk
        holdTime = signature
        sprayWindow = spray
        sprayBursts = bursts
        snoozeWindow = snooze
    }

    /// Repetitions of an action's beat at the canvas count (`FigureVariation.repeats` nil).
    static func canvasRepeats(_ action: FigureAction) -> Int {
        switch action {
        case .rest, .sideStretch, .champagne, .flex, .slip: 1
        case .swing, .pullUp, .handstand: 2
        case .wave, .jumpingJacks, .march, .flag, .climb, .wormWalk, .celebrate, .nap: 3
        case .run: runCycles
        }
    }

    /// How far `action` carries the figure along the edge with `repeats`
    /// beats, grid units — for the actions whose limbs set it (`walkDistance`);
    /// nil for the rest.
    static func travel(_ action: FigureAction, repeats: Int) -> Double? {
        switch action {
        case .climb: 2 * FigureEdgePoses.climbReach * Double(repeats)
        case .wormWalk: FigureEdgePoses.wormStride * Double(repeats)
        case .run: FigureJoints.edgeRunStride * Double(repeats)
        default: nil
        }
    }

    /// The shortest travel `action` needs (`travel` at the fewest repeats
    /// `FigureVariation.repeatRange` allows); nil when it stays put.
    static func minimumTravel(_ action: FigureAction) -> Double? {
        // The run is cut to the cycles that fit (at least one), so it only
        // needs room for one.
        if action == .run { return travel(.run, repeats: 1) }
        return travel(action, repeats: FigureVariation.repeatRange(action).lowerBound)
    }

    /// The steps from `hiddenPose(entrance, edge:)` up to the edge's rest.
    /// Only the top uses `entrance`: the bottom lowers itself from behind the
    /// card on bent arms (hands sliding down the grip line) and straightens
    /// into the hang. A side has none: it has no rest out from behind the
    /// card, its actions come out their own way (`FigureEdgePoses.Route`).
    static func entranceSteps(_ entrance: FigureEntrance, edge: FigureEdge = .top) -> [Step] {
        let poses = FigureEdgePoses.self
        switch edge {
        case .bottom:
            return [
                Step(duration: 0.5, joints: poses.pullTop, limbs: poses.hangGrips, flows: true),
                Step(duration: 0.32, joints: poses.hang, limbs: poses.hangGrips),
                Step(duration: 0.14, joints: poses.hangSag, limbs: poses.hangGrips),
                Step(duration: 0.18, joints: poses.hang, limbs: poses.hangGrips),
            ]
        case .leading, .trailing:
            return []
        case .top:
            break
        }
        let rest = FigureJoints.rest
        switch entrance {
        case .spring:
            return [
                Step(duration: 0.36, joints: rest.with { $0.y = -3 }, easing: .out),
                Step(duration: 0.16, joints: rest), Step(duration: 0.14, joints: rest),
            ]
        case .climb:
            return climbSteps
        }
    }

    /// The entrance played backwards: from rest down to `hiddenPose(entrance)`,
    /// each segment with the same length, limbs and the reversed easing.
    static func exitSteps(_ entrance: FigureEntrance, edge: FigureEdge = .top) -> [Step] {
        reversed(entranceSteps(entrance, edge: edge), from: hiddenPose(entrance, edge: edge))
    }

    /// `steps` (which start at `start`) played backwards, ending at `start`:
    /// each segment with the same length, limbs and the reversed easing.
    static func reversed(_ steps: [Step], from start: FigureJoints) -> [Step] {
        let poses = [start] + steps.map(\.joints)
        return steps.indices.reversed().map { i in
            Step(
                duration: steps[i].duration, joints: poses[i], easing: steps[i].easing.reversed, limbs: steps[i].limbs,
                flows: i > 0 && steps[i - 1].flows
            )
        }
    }

    /// The pose an edge's actions start and end in: standing with hands on
    /// hips (top), hanging (bottom). A side has no rest out from behind the
    /// card: its actions start and end in their own held pose
    /// (`FigureEdgePoses.Route`), so its rest is the hidden pose — the stage
    /// never plays a rest at a side.
    static func restPose(_ edge: FigureEdge) -> FigureJoints {
        switch edge {
        case .top: .rest
        case .bottom: FigureEdgePoses.hang
        case .leading, .trailing: FigureEdgePoses.sideHidden
        }
    }

    /// Out of sight at `edge` after ducking to relocate.
    static func duckPose(_ edge: FigureEdge) -> FigureJoints {
        edge == .top ? FigureJoints.rest.with { $0.y = 64 + behind } : hiddenPose(.spring, edge: edge)
    }

    /// Run cycles played by `run` (≈ 2.6 s at tempo 1).
    static let runCycles = 4
    /// Keyframes per run cycle — enough that linear blends read as a curve
    /// and the planted foot doesn't drift between samples. 50, so that the
    /// end of each stance (36 % of a cycle, 18 samples) and the half cycle
    /// (25) fall on a keyframe: a blend across the lift-off would raise the
    /// foot before it leaves.
    static let runSamplesPerCycle = 50

    /// Fully behind the card, ready for `entrance`.
    static func hiddenPose(_ entrance: FigureEntrance, edge: FigureEdge = .top) -> FigureJoints {
        switch edge {
        case .bottom: return FigureEdgePoses.hangHidden
        case .leading, .trailing: return FigureEdgePoses.sideHidden
        case .top: break
        }
        return switch entrance {
        case .spring: FigureJoints.rest.with { $0.y = 64 + behind }
        case .climb: climbHang.with { $0.y = 78 + behind }
        }
    }

    /// Hanging behind the card by the hands: arms straight up, hands just
    /// over the edge, the rest of the body hidden (also the slip's catch).
    static let climbHang = FigureJoints.rest.with {
        $0.armL = -168; $0.elbowL = 0; $0.armR = 168; $0.elbowR = 0
        $0.legL = -3; $0.legR = 3; $0.y = 63 + behind
    }
    /// Pulled up on the edge, elbows out, the head over it.
    static let climbPulled = climbHang.with {
        $0.armL = -120; $0.elbowL = 187; $0.armR = 120; $0.elbowR = -187
        $0.legL = -8; $0.kneeL = 10; $0.legR = 6; $0.kneeR = -6; $0.y = 36 + behind
    }
    /// A knee up on the edge, the arms pushing down.
    static let climbKnee = FigureJoints.rest.with {
        $0.armL = -40; $0.elbowL = 0; $0.armR = 40; $0.elbowR = 0
        $0.legL = -105; $0.kneeL = 115; $0.legR = 4; $0.kneeR = 0
        $0.lean = -4; $0.y = 14 + behind; $0.tilt = -5
    }

    /// One foot on the edge, the body coming up over it, the other leg still
    /// behind the card.
    static let climbStep = FigureJoints.rest.with {
        $0.armL = -34; $0.elbowL = 44; $0.armR = 44; $0.elbowR = -40
        $0.legR = 5; $0.kneeR = -4; $0.lean = 4; $0.x = -1.5; $0.y = 17; $0.tilt = -2
    }.placing(.legL, at: FigureEdgePoses.footL, bend: 1)

    /// The climb after `hiddenPose(.climb)`: grab, hang, pull up (elbows out,
    /// hands stay on the edge), press up on straight arms, a foot onto the
    /// edge, and the leg pushes the rest up. 1.4 s at tempo 1.
    private static let climbSteps: [Step] = {
        let sag = climbHang.with { $0.y = 63.5 + behind; $0.tilt = 4 }
        return [
            Step(duration: 0.22, joints: climbHang, easing: .out),
            Step(duration: 0.12, joints: sag),
            Step(duration: 0.36, joints: climbPulled, flows: true),
        ] + climbUpSteps
    }()
    /// From `climbPulled` up to standing (the climb's end, the slip's too).
    static let climbUpSteps: [Step] = [
        Step(duration: 0.24, joints: climbKnee, flows: true),
        Step(duration: 0.18, joints: climbStep, flows: true),
        Step(duration: 0.28, joints: .rest, limbs: LimbPaths(legL: LimbPath(bend: 1))),
    ]

    /// 0…1 along the walk at `time` (0 before, 1 after); nil when the
    /// sequence doesn't walk. With `walkDistance` it follows the travelling
    /// segments and their easings (in step with the held limbs), else one
    /// eased glide over `walkWindow`.
    func walkProgress(at time: Double) -> Double? {
        guard let window = walkWindow else { return nil }
        if let distance = walkDistance, distance > 0 {
            var travelled = 0.0
            for (a, b) in zip(keyframes, keyframes.dropFirst()) where b.travel > 0 {
                if time >= b.time {
                    travelled += b.travel
                } else if time > a.time {
                    travelled += b.travel * Self.ease((time - a.time) / max(b.time - a.time, 1e-6), b.easing)
                }
            }
            return travelled / distance
        }
        let u = min(max((time - window.lowerBound) / max(window.upperBound - window.lowerBound, 1e-6), 0), 1)
        return Self.ease(u, .inOut)
    }

    /// The shortest still stretch worth stopping the clock for, seconds.
    static let minimumStill = 0.15

    /// Stretches where an effect beside the figure moves on its own, even
    /// while the pose holds: the champagne's drops (`sprayWindow` and the
    /// flight after it), the nap's Z glyphs (`snoozeWindow` and their fade).
    var effectWindows: [ClosedRange<Double>] {
        [
            sprayWindow.map { $0.lowerBound...($0.upperBound + ChampagneSpray.tail) },
            snoozeWindow.map { $0.lowerBound...($0.upperBound + SnoozeZs.fadeOut) },
        ].compactMap { $0 }
    }

    /// Stretches where nothing moves (the same pose at both ends, no walk,
    /// no fade, no effect), merged when adjacent: the animation clock can
    /// stop there.
    var stillWindows: [ClosedRange<Double>] {
        guard !fadesIn else { return [] }
        var windows: [ClosedRange<Double>] = []
        for (a, b) in zip(keyframes, keyframes.dropFirst()) where a.joints == b.joints && b.time > a.time {
            if let walk = walkWindow, walk.overlaps(a.time...b.time), walk.upperBound > a.time, walk.lowerBound < b.time {
                continue
            }
            if let last = windows.last, abs(last.upperBound - a.time) < 1e-9 {
                windows[windows.count - 1] = last.lowerBound...b.time
            } else {
                windows.append(a.time...b.time)
            }
        }
        // An effect still moving cuts its part out of a window.
        let effects = effectWindows
        let free = windows.flatMap { window in
            effects.reduce([window]) { parts, effect in
                parts.flatMap { part -> [ClosedRange<Double>] in
                    guard effect.lowerBound < part.upperBound, effect.upperBound > part.lowerBound else { return [part] }
                    var left: [ClosedRange<Double>] = []
                    if effect.lowerBound > part.lowerBound { left.append(part.lowerBound...effect.lowerBound) }
                    if effect.upperBound < part.upperBound { left.append(effect.upperBound...part.upperBound) }
                    return left
                }
            }
        }
        return free.filter { $0.upperBound - $0.lowerBound >= Self.minimumStill }
    }

    /// The pose at `time` seconds from the start (clamped to the ends).
    func joints(at time: Double) -> FigureJoints {
        guard let first = keyframes.first else { return .rest }
        if time <= first.time { return first.joints }
        for (a, b) in zip(keyframes, keyframes.dropFirst()) where time <= b.time {
            // Keyframes themselves are exact.
            if time == b.time, b.time > a.time { return b.joints }
            let u = (time - a.time) / max(b.time - a.time, 1e-6)
            let progress = Self.ease(u, b.easing)
            let pose = FigureMotionCurve.pose(from: a, to: b, u: u, progress: progress)
            // Between keyframes the placed limbs are re-solved so grips hold.
            guard !b.limbs.isEmpty, u > 0, u < 1, a.joints != b.joints else { return pose }
            return Self.placingLimbs(pose, paths: b.limbs, from: a.joints, to: b.joints, progress: progress, u: u)
        }
        return final
    }

    /// `pose` with each limb in `paths` re-solved onto its path: the straight
    /// line from where it is in `start` to where it is in `end`, at
    /// `progress` (the segment's eased time), lifted by `lift · sin(π·u)`.
    static func placingLimbs(
        _ pose: FigureJoints, paths: LimbPaths, from start: FigureJoints, to end: FigureJoints,
        progress: Double, u: Double
    ) -> FigureJoints {
        let first = FigureSkeleton(start), last = FigureSkeleton(end)
        let arc = sin(.pi * u)
        return FigureLimb.allCases.reduce(pose) { pose, limb in
            guard let path = paths[limb] else { return pose }
            let a = first.end(of: limb), b = last.end(of: limb)
            let target = CGPoint(
                x: a.x + (b.x - a.x) * progress + path.lift.dx * arc,
                y: a.y + (b.y - a.y) * progress + path.lift.dy * arc
            )
            return path.nearest ? pose.placingNearest(limb, at: target) : pose.placing(limb, at: target, bend: path.bend)
        }
    }

    /// Opacity at `time` — only the Reduce Motion entrance fades.
    func opacity(at time: Double) -> Double {
        fadesIn ? min(1, max(0, time / 0.2)) : 1
    }

    static func ease(_ u: Double, _ easing: Easing) -> Double {
        switch easing {
        case .inOut:
            return u * u * (3 - 2 * u)
        case .out:
            let c1 = 1.70158, c3 = c1 + 1
            return 1 + c3 * pow(u - 1, 3) + c1 * pow(u - 1, 2)
        case .in:
            return u * u * u
        case .linear:
            return u
        case .backIn:
            return 1 - ease(1 - u, .out)
        case .outCubic:
            return 1 - ease(1 - u, .in)
        case .quadIn:
            return u * u
        case .quadOut:
            return 1 - (1 - u) * (1 - u)
        }
    }
}

/// Joint positions of a pose in the 100×84 grid (the canvas's ground at y 84).
struct FigureSkeleton: Equatable, Sendable {
    static let gridSize = CGSize(width: 100, height: 84)
    /// The card's edge for the peeking figure: the standing feet (round caps
    /// included) end right on it.
    static let edgeY: CGFloat = 108
    /// What the peeking figure draws: the full width, from above the head
    /// (room for jumps and raised arms) down to the card's edge.
    static let peekBox = CGRect(x: 0, y: 0, width: gridSize.width, height: edgeY)
    static let torsoWidth: CGFloat = 12
    static let limbWidth: CGFloat = 8.5
    static let headRadius: CGFloat = 8.2
    /// Bone lengths, grid units.
    static let upperArm = 15.0
    static let forearm = 14.0
    static let thigh = 17.0
    static let shin = 17.0

    var hip: CGPoint
    var torsoTop: CGPoint
    var head: CGPoint
    /// Shoulder → elbow → hand.
    var armL: [CGPoint]
    var armR: [CGPoint]
    /// Hip → knee → foot.
    var legL: [CGPoint]
    var legR: [CGPoint]

    init(_ p: FigureJoints) {
        func add(_ point: CGPoint, _ length: Double, _ degrees: Double) -> CGPoint {
            let r = degrees * .pi / 180
            return CGPoint(x: point.x + length * sin(r), y: point.y + length * cos(r))
        }
        let hip = CGPoint(x: 50 + p.x, y: 70 + p.y)
        let body = 180 - p.lean
        // In profile both shoulders and both hips sit on one point.
        let spread = 1 - min(max(p.profile, 0), 1)
        let shoulder = add(hip, 22, body)
        let shoulderL = add(shoulder, 5 * spread, body + 90)
        let shoulderR = add(shoulder, 5 * spread, body - 90)
        let elbowL = add(shoulderL, Self.upperArm, p.armL - p.lean)
        let elbowR = add(shoulderR, Self.upperArm, p.armR - p.lean)
        let hipL = CGPoint(x: hip.x - 2.5 * spread, y: hip.y)
        let hipR = CGPoint(x: hip.x + 2.5 * spread, y: hip.y)
        let kneeL = add(hipL, Self.thigh, p.legL)
        let kneeR = add(hipR, Self.thigh, p.legR)

        // Mirror around the hip for a figure facing left.
        func m(_ point: CGPoint) -> CGPoint {
            CGPoint(x: hip.x + (point.x - hip.x) * p.facing, y: point.y)
        }
        self.hip = hip
        self.torsoTop = m(add(hip, 24, body))
        self.head = m(add(hip, 40, 180 - p.lean - p.tilt))
        self.armL = [shoulderL, elbowL, add(elbowL, Self.forearm, p.armL + p.elbowL - p.lean)].map(m)
        self.armR = [shoulderR, elbowR, add(elbowR, Self.forearm, p.armR + p.elbowR - p.lean)].map(m)
        self.legL = [hipL, kneeL, add(kneeL, Self.shin, p.legL + p.kneeL)].map(m)
        self.legR = [hipR, kneeR, add(kneeR, Self.shin, p.legR + p.kneeR)].map(m)
        self.farLimbOpacity = 1 + (FigureJoints.farLimbOpacity - 1) * (1 - spread)
    }

    /// Shoulder → elbow → hand or hip → knee → foot of `limb`.
    func chain(_ limb: FigureLimb) -> [CGPoint] {
        switch limb {
        case .armL: armL
        case .armR: armR
        case .legL: legL
        case .legR: legR
        }
    }

    /// The hand or foot of `limb`.
    func end(of limb: FigureLimb) -> CGPoint { chain(limb)[2] }

    /// Opacity of the `L` arm and leg: 1 from the front, fading in profile.
    var farLimbOpacity: Double
}

/// Where along the card's top edge the figure stands — a fraction of the free
/// width (0 = leftmost, 1 = rightmost spot), so it doesn't always pop up in
/// the same place.
enum FigurePlacement {
    /// The smallest jump between two spots, as a fraction of the free width.
    static let minimumJump = 0.35

    /// A side's spots moved into `range` after the viewport changed — nil =
    /// leave them (the figure stays on its card, clipped, as while scrolling):
    /// when the range is only a point (too little of the side shows for the
    /// box), or when clamping would squash a climb into one spot — it would
    /// jump there and climb in place.
    static func reclamped(
        spot: Double, walkTarget: Double, into range: ClosedRange<Double>
    ) -> (spot: Double, walkTarget: Double)? {
        guard range.upperBound - range.lowerBound > 1e-6 else { return nil }
        let clamp = { (value: Double) in min(max(value, range.lowerBound), range.upperBound) }
        let moved = (spot: clamp(spot), walkTarget: clamp(walkTarget))
        let travels = abs(walkTarget - spot) > 1e-6
        if travels, abs(moved.walkTarget - moved.spot) <= 1e-6 { return nil }
        return moved
    }

    /// A fresh spot for an entrance.
    static func random(using generator: inout some RandomNumberGenerator) -> Double {
        Double.random(in: 0...1, using: &generator)
    }

    /// A new spot at least `minimumJump` away from `current`.
    static func next(from current: Double, using generator: inout some RandomNumberGenerator) -> Double {
        let current = min(max(current, 0), 1)
        var candidates: [ClosedRange<Double>] = []
        if current - minimumJump >= 0 { candidates.append(0...(current - minimumJump)) }
        if current + minimumJump <= 1 { candidates.append((current + minimumJump)...1) }
        guard let range = candidates.randomElement(using: &generator) else { return current < 0.5 ? 1 : 0 }
        return Double.random(in: range, using: &generator)
    }

    /// Where a walk of `distance` grid units from `spot` ends: up a side
    /// (`direction` -1, toward smaller fractions) or along the top (+1 =
    /// right), at `scale` points per grid unit on an edge whose spots 0…1
    /// span `span` points (`PeekingFigureMetrics.travelSpan`).
    static func travelTarget(
        from spot: Double, distance: Double, direction: Double, scale: CGFloat, span: CGFloat
    ) -> Double {
        let fraction = distance * Double(scale) / max(Double(span), 1)
        return min(max(spot + direction * fraction, 0), 1)
    }

    /// Top of a side figure's box for `fraction` (0 = highest spot) along
    /// `track`, `margin` clear of both ends.
    static func sideTop(fraction: Double, track: ClosedRange<CGFloat>, boxHeight: CGFloat, margin: CGFloat) -> CGFloat {
        let free = max(0, track.upperBound - track.lowerBound - 2 * margin - boxHeight)
        return track.lowerBound + margin + free * CGFloat(min(max(fraction, 0), 1))
    }

    /// Trailing inset of the figure's box for `fraction` on a card `cardWidth`
    /// wide: between `margin` from the right and `margin` from the left edge.
    static func trailingInset(fraction: Double, cardWidth: CGFloat, figureWidth: CGFloat, margin: CGFloat) -> CGFloat {
        let free = max(0, cardWidth - 2 * margin - figureWidth)
        return margin + free * (1 - CGFloat(min(max(fraction, 0), 1)))
    }
}

/// The actions an edge plays, drawn at random each cycle (opt-in ones only
/// on anchors that list them).
enum FigureRepertoire {
    /// Actions played only on anchors that list them
    /// (`figureAnchor(_:edges:actions:)`), never drawn at random elsewhere.
    static let optIn: Set<FigureAction> = [.celebrate, .champagne, .flex]

    /// Actions on the top edge, opt-in ones included.
    static let top: [FigureAction] = [
        .wave, .jumpingJacks, .sideStretch, .march, .wormWalk, .handstand, .run, .nap, .slip,
        .celebrate, .champagne, .flex,
    ]
    /// Actions hanging under the bottom edge.
    static let bottom: [FigureAction] = [.swing, .pullUp]
    /// Actions at a side edge.
    static let side: [FigureAction] = [.flag, .climb]

    /// The repertoire of `edge`.
    static func actions(for edge: FigureEdge) -> [FigureAction] {
        switch edge {
        case .top: top
        case .bottom: bottom
        case .leading, .trailing: side
        }
    }

    /// Actions at a side at the screen's edge: no room beside the card to
    /// hang out or hold a flag, only to climb.
    static let screenEdgeSide: [FigureAction] = [.climb]

    /// The repertoire of `edge` with room to travel `room` grid units along
    /// it: actions whose limbs need more (`FigureTimeline.minimumTravel` —
    /// the climb on a short side, the worm walk on a narrow card) drop out.
    /// A side `atScreenEdge` only climbs (`screenEdgeSide`).
    static func actions(for edge: FigureEdge, room: Double, atScreenEdge: Bool = false) -> [FigureAction] {
        let all = edge.isSide && atScreenEdge ? screenEdgeSide : actions(for: edge)
        return all.filter { (FigureTimeline.minimumTravel($0) ?? 0) <= room + 1e-9 }
    }

    /// How often `action` is drawn among the others of its edge (1 = as
    /// often): the nap, by far the longest, a third as often.
    static func weight(_ action: FigureAction) -> Double {
        action == .nap ? 1.0 / 3 : 1
    }

    /// A random action from `actions` by `weight`, never `previous` twice
    /// in a row (unless it is the only one).
    static func next(
        after previous: FigureAction?, from actions: [FigureAction] = top,
        using generator: inout some RandomNumberGenerator
    ) -> FigureAction {
        next(after: previous, from: actions, fallback: .rest, weight: weight, using: &generator)
    }

    /// A random one of `actions` (of any character), never `previous` twice
    /// in a row unless it is the only one; `fallback` when there are none.
    /// Drawn by `weight` (nil = evenly); evenly weighted it is the same
    /// draw as without, so seeded picks don't change.
    static func next<Action: Equatable>(
        after previous: Action?, from actions: [Action], fallback: Action,
        weight: ((Action) -> Double)? = nil,
        using generator: inout some RandomNumberGenerator
    ) -> Action {
        let fresh = actions.filter { $0 != previous }
        let pool = fresh.isEmpty ? actions : fresh
        let weights = weight.map { weight in pool.map { max(weight($0), 0) } } ?? []
        let total = weights.reduce(0, +)
        guard total > 0, let first = weights.first, weights.contains(where: { $0 != first }) else {
            return pool.randomElement(using: &generator) ?? fallback
        }
        var roll = Double.random(in: 0..<total, using: &generator)
        for (action, share) in zip(pool, weights) {
            roll -= share
            if roll < 0 { return action }
        }
        return pool.last ?? fallback
    }
}

/// The figure's footprint at each edge, in points — what an anchor needs.
struct FigureSizes: Equatable, Sendable {
    /// Height of the strip above a top edge.
    var figureHeight: CGFloat
    /// Smallest anchor width for the top and bottom (figure + both margins).
    var minWidth: CGFloat
    /// Height of the strip under a bottom edge.
    var hangHeight: CGFloat
    /// Smallest anchor height for a side (the side box + both margins).
    var sideMinHeight: CGFloat
    /// Smallest on-screen height of a side for the climb: `sideMinHeight`
    /// plus its shortest climb (`FigureTimeline.minimumTravel(.climb)`).
    /// Shorter sides still take the flag.
    var climbMinHeight: CGFloat = 0
    /// A side closer than this to the viewport's edge is at the screen's
    /// edge: no room beside the card, so it only climbs there
    /// (`FigureAnchorPicker.isAtScreenEdge`).
    var screenEdgeGap: CGFloat = 0
}

/// Which marked view (`figureAnchor`) the figure comes out from behind next —
/// pure rules over frames in the stage's space.
enum FigureAnchorPicker {
    /// Room the card's edge needs above the bottom of the viewport.
    static let bottomClearance: CGFloat = 24

    /// The smallest anchor width that fits the figure between both margins.
    static func minimumWidth(figureWidth: CGFloat, margin: CGFloat) -> CGFloat {
        2 * margin + figureWidth
    }

    /// The figure fits on `rect`'s top edge and the whole of it shows:
    /// wide enough, horizontally inside `viewport`, the head below its top
    /// and the edge clear of its bottom. A nil viewport is unbounded.
    static func isEligible(rect: CGRect, viewport: CGRect?, figureHeight: CGFloat, minWidth: CGFloat) -> Bool {
        guard rect.width >= minWidth else { return false }
        guard let viewport else { return true }
        return rect.minX >= viewport.minX - 0.5
            && rect.maxX <= viewport.maxX + 0.5
            && rect.minY - figureHeight >= viewport.minY
            && rect.minY + bottomClearance <= viewport.maxY
    }

    /// The figure fits at `edge` of `rect` and the whole of it shows. Top as
    /// `isEligible(rect:viewport:figureHeight:minWidth:)`; bottom: wide enough,
    /// the edge on screen and the hang above the viewport's bottom; sides: tall
    /// enough, with that much of the card's height on screen and the side
    /// edge itself on screen — at the screen's edge (`isAtScreenEdge`, it
    /// only climbs there) tall enough on screen for the climb.
    static func isEligible(rect: CGRect, edge: FigureEdge, viewport: CGRect?, sizes: FigureSizes) -> Bool {
        switch edge {
        case .top:
            return isEligible(
                rect: rect, viewport: viewport, figureHeight: sizes.figureHeight, minWidth: sizes.minWidth
            )
        case .bottom:
            guard rect.width >= sizes.minWidth else { return false }
            guard let viewport else { return true }
            return rect.minX >= viewport.minX - 0.5
                && rect.maxX <= viewport.maxX + 0.5
                && rect.maxY >= viewport.minY + bottomClearance
                && rect.maxY + sizes.hangHeight <= viewport.maxY
        case .leading, .trailing:
            guard rect.height >= sizes.sideMinHeight else { return false }
            guard let viewport else { return true }
            // The figure stands beside the card: the edge itself must be on
            // screen (the figure past it may be cut by the screen's edge).
            let x = edge == .trailing ? rect.maxX : rect.minX
            let track = sideTrack(rect: rect, viewport: viewport)
            let needed = isAtScreenEdge(rect: rect, edge: edge, viewport: viewport, gap: sizes.screenEdgeGap)
                ? max(sizes.sideMinHeight, sizes.climbMinHeight)
                : sizes.sideMinHeight
            return x >= viewport.minX - 0.5
                && x <= viewport.maxX + 0.5
                && track.upperBound - track.lowerBound >= needed
        }
    }

    /// `edge` of `rect` is a side less than `gap` from the viewport's edge
    /// on that side — no room beside the card. Never for top and bottom, or
    /// without a viewport (a single card).
    static func isAtScreenEdge(rect: CGRect, edge: FigureEdge, viewport: CGRect?, gap: CGFloat) -> Bool {
        guard let viewport else { return false }
        switch edge {
        case .top, .bottom: return false
        case .trailing: return viewport.maxX - rect.maxX < gap
        case .leading: return rect.minX - viewport.minX < gap
        }
    }

    /// The part of `rect`'s height a side figure may use: what is on screen.
    static func sideTrack(rect: CGRect, viewport: CGRect?) -> ClosedRange<CGFloat> {
        let top = max(rect.minY, viewport?.minY ?? rect.minY)
        let bottom = min(rect.maxY, viewport?.maxY ?? rect.maxY)
        return top...max(top, bottom)
    }

    /// Where the figure comes out next, among the allowed, eligible edges of
    /// the anchors, preferring in turn: a place that `offersAny` (it has an
    /// action to play there, nil = any), a place that `offersFresh` (it can
    /// play something other than the last action — nil = any), another
    /// anchor than `current`, another edge than `currentEdge` of the same
    /// anchor. Among what is left an edge is drawn by `FigureEdge.weight`,
    /// then an anchor with it. `viewportFor` narrows the visible area per anchor
    /// (the scroll view it sits in); nil = `viewport` for all. nil when no
    /// anchor fits anywhere.
    static func nextPlacement<ID: Hashable>(
        current: ID?, currentEdge: FigureEdge? = nil,
        candidates: [(id: ID, rect: CGRect, edges: FigureEdges)], viewport: CGRect?,
        viewportFor: ((ID) -> CGRect?)? = nil,
        sizes: FigureSizes, allowed: FigureEdges = .all,
        offersAny: ((_ id: ID, _ rect: CGRect, _ edge: FigureEdge) -> Bool)? = nil,
        offersFresh: ((_ id: ID, _ rect: CGRect, _ edge: FigureEdge) -> Bool)? = nil,
        using generator: inout some RandomNumberGenerator
    ) -> (id: ID, edge: FigureEdge)? {
        let pairs = candidates.flatMap { candidate in
            FigureEdge.allCases
                .filter { candidate.edges.intersection(allowed).contains($0.member) }
                .filter {
                    isEligible(
                        rect: candidate.rect, edge: $0, viewport: viewportFor?(candidate.id) ?? viewport, sizes: sizes
                    )
                }
                .map { (id: candidate.id, rect: candidate.rect, edge: $0) }
        }
        func preferring(
            _ pool: [(id: ID, rect: CGRect, edge: FigureEdge)],
            _ keep: ((id: ID, rect: CGRect, edge: FigureEdge)) -> Bool
        ) -> [(id: ID, rect: CGRect, edge: FigureEdge)] {
            let kept = pool.filter(keep)
            return kept.isEmpty ? pool : kept
        }
        var pool = preferring(pairs) { offersAny?($0.id, $0.rect, $0.edge) ?? true }
        pool = preferring(pool) { offersFresh?($0.id, $0.rect, $0.edge) ?? true }
        pool = preferring(pool) { $0.id != current }
        pool = preferring(pool) { $0.id != current || $0.edge != currentEdge }
        let edges = FigureEdge.allCases.filter { edge in pool.contains { $0.edge == edge } }
        guard let edge = weightedEdge(edges, using: &generator) else { return nil }
        return pool.filter { $0.edge == edge }.randomElement(using: &generator).map { (id: $0.id, edge: $0.edge) }
    }

    /// The edges among `allowed` a play without an action (the rest) may
    /// use: all of them for a character that rests at every edge; else (the
    /// human, who has no rest at a side) never a side, and only the top
    /// when it is allowed.
    static func restingEdges(allowed: FigureEdges, restsAtSides: Bool) -> FigureEdges {
        guard !restsAtSides else { return allowed }
        let edges = allowed.subtracting([.leading, .trailing])
        return edges.contains(.top) ? .top : edges
    }

    /// Where a play without an action goes, among `allowed` (its
    /// `restingEdges`): an edge of `current` when one fits there, in the
    /// order top, bottom; else another placement (`nextPlacement`); nil
    /// when none fits.
    static func restingPlacement<ID: Hashable>(
        current: ID?, candidates: [(id: ID, rect: CGRect, edges: FigureEdges)], viewport: CGRect?,
        viewportFor: ((ID) -> CGRect?)? = nil, sizes: FigureSizes, allowed: FigureEdges,
        using generator: inout some RandomNumberGenerator
    ) -> (id: ID, edge: FigureEdge)? {
        if let current, let candidate = candidates.first(where: { $0.id == current }) {
            let visible = viewportFor?(current) ?? viewport
            let edge = FigureEdge.allCases.first {
                candidate.edges.intersection(allowed).contains($0.member)
                    && isEligible(rect: candidate.rect, edge: $0, viewport: visible, sizes: sizes)
            }
            if let edge { return (id: current, edge: edge) }
        }
        return nextPlacement(
            current: current, candidates: candidates, viewport: viewport, viewportFor: viewportFor,
            sizes: sizes, allowed: allowed, using: &generator
        )
    }

    /// One of `edges`, drawn by `FigureEdge.weight` (renormalized).
    static func weightedEdge(
        _ edges: [FigureEdge], using generator: inout some RandomNumberGenerator
    ) -> FigureEdge? {
        let total = edges.reduce(0) { $0 + $1.weight }
        guard total > 0 else { return nil }
        var roll = Double.random(in: 0..<total, using: &generator)
        for edge in edges {
            roll -= edge.weight
            if roll < 0 { return edge }
        }
        return edges.last
    }

    /// A random eligible anchor other than `current`; `current` only when it
    /// is the one eligible anchor; nil when none is.
    static func next<ID: Hashable>(
        current: ID?, candidates: [(id: ID, rect: CGRect)], viewport: CGRect?,
        figureHeight: CGFloat, minWidth: CGFloat, using generator: inout some RandomNumberGenerator
    ) -> ID? {
        let eligible = candidates.filter {
            isEligible(rect: $0.rect, viewport: viewport, figureHeight: figureHeight, minWidth: minWidth)
        }.map(\.id)
        let others = eligible.filter { $0 != current }
        return (others.isEmpty ? eligible : others).randomElement(using: &generator)
    }
}
