import Foundation

/// How the rig moves *through* its keyframes instead of stopping at each one.
///
/// A plain `.inOut` segment is a cubic with zero speed at both ends, so a
/// sequence of them halts at every keyframe. A keyframe that `flows` gets a
/// speed instead: the one that makes the acceleration continuous there (a
/// cubic spline over the run of flowing keyframes), limited so no joint
/// overshoots the poses. A joint that turns back at a keyframe still comes to
/// rest there, so the poses stay as crisp as they were drawn.
///
/// In a `flight` segment nothing pushes on the ground: the body's height
/// follows a parabola, whatever the limbs do.
enum FigureMotionCurve {
    /// `frames` with the speeds of the flowing keyframes filled in.
    static func resolved(_ frames: [FigureTimeline.Keyframe]) -> [FigureTimeline.Keyframe] {
        guard frames.contains(where: \.flows) else { return frames }
        var frames = frames
        var i = 1
        while i < frames.count - 1 {
            guard canFlow(frames, i) else { i += 1; continue }
            var end = i
            while end + 1 < frames.count - 1, canFlow(frames, end + 1) { end += 1 }
            solve(&frames, i...end)
            i = end + 1
        }
        fly(&frames)
        return frames
    }

    /// The pose between `a` and `b`, `u` (0…1) of the way in time, on the
    /// segment's curve; `progress` is `u` eased.
    static func pose(
        from a: FigureTimeline.Keyframe, to b: FigureTimeline.Keyframe, u: Double, progress: Double
    ) -> FigureJoints {
        var pose = a.joints.interpolated(to: b.joints, progress)
        let length = b.time - a.time
        if b.easing == .inOut {
            // The cubic Hermite's speed terms, on top of the smoothstep.
            if let speed = a.velocity {
                let k = u * (1 - u) * (1 - u) * length
                pose = pose.zipped(speed) { $0 + $1 * k }
            }
            if let speed = b.velocity {
                let k = -u * u * (1 - u) * length
                pose = pose.zipped(speed) { $0 + $1 * k }
            }
        }
        if b.flight {
            let start = (a.velocity?.y ?? 0) * length
            pose.y = a.joints.y + start * u + (b.joints.y - a.joints.y - start) * u * u
        }
        return pose
    }

    /// Only between two plain segments: the other easings set their own speeds.
    private static func canFlow(_ frames: [FigureTimeline.Keyframe], _ i: Int) -> Bool {
        frames[i].flows && frames[i].easing == .inOut && frames[i + 1].easing == .inOut
            && frames[i].time - frames[i - 1].time > 1e-6 && frames[i + 1].time - frames[i].time > 1e-6
    }

    /// The spline's speeds over `run`, at rest just before and after it
    /// (the tridiagonal system, solved for all joints at once).
    private static func solve(_ frames: inout [FigureTimeline.Keyframe], _ run: ClosedRange<Int>) {
        func slope(_ i: Int) -> FigureJoints {
            let dt = frames[i].time - frames[i - 1].time
            return frames[i - 1].joints.zipped(frames[i].joints) { ($1 - $0) / dt }
        }
        var above: [Double] = []
        var speeds: [FigureJoints] = []
        for i in run {
            let before = frames[i].time - frames[i - 1].time, after = frames[i + 1].time - frames[i].time
            let right = slope(i).zipped(slope(i + 1)) { 3 * (after * $0 + before * $1) }
            let pivot = 2 * (before + after) - after * (above.last ?? 0)
            above.append(before / pivot)
            // At rest before the run: nothing carried over for its first keyframe.
            let carried = speeds.last ?? right.zipped(right) { _, _ in 0 }
            speeds.append(right.zipped(carried) { ($0 - after * $1) / pivot })
        }
        for k in speeds.indices.dropLast().reversed() {
            let factor = above[k]
            speeds[k] = speeds[k].zipped(speeds[k + 1]) { $0 - factor * $1 }
        }
        for (k, i) in run.enumerated() {
            // No overshoot: at most three times the slower side's pace, none
            // where the joint turns back.
            let limit = slope(i).zipped(slope(i + 1)) { a, b in
                a * b <= 0 ? 0 : 3 * (a < 0 ? max(a, b) : min(a, b))
            }
            frames[i].velocity = speeds[k].zipped(limit) { speed, limit in
                speed * limit <= 0 ? 0 : (limit < 0 ? max(speed, limit) : min(speed, limit))
            }
        }
    }

    /// The body's vertical speed where it leaves the ground and lands:
    /// rising, it runs out at the top; falling, it starts from there (or
    /// carries on from the flight segment before).
    private static func fly(_ frames: inout [FigureTimeline.Keyframe]) {
        for i in frames.indices.dropFirst() where frames[i].flight {
            let dt = frames[i].time - frames[i - 1].time
            guard dt > 1e-6 else { continue }
            let mean = (frames[i].joints.y - frames[i - 1].joints.y) / dt
            let start: Double = if mean < 0 {
                2 * mean
            } else if frames[i - 1].flight {
                frames[i - 1].velocity?.y ?? 0
            } else {
                0
            }
            if frames[i - 1].velocity != nil { frames[i - 1].velocity?.y = start }
            // Touching down, the knees can't sink faster than they give.
            var end = 2 * mean - start
            if i + 1 < frames.count, !frames[i + 1].flight, end > 0 {
                let give = frames[i + 1].joints.y - frames[i].joints.y
                end = min(end, 3 * max(give, 0) / max(frames[i + 1].time - frames[i].time, 1e-6))
            }
            frames[i].velocity?.y = end
        }
    }
}
