import SwiftUI
import Defaults

struct RealTimeWaveformScrubberView: View {
    let color: Color
    let secondaryColor: Color?
    let progress: Double
    let minHeight: CGFloat

    @State private var smoother = MagnitudeSmoother()

    var body: some View {
        TimelineView(.animation) { context in
            let magnitudes = smoother.magnitudes
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    // Background (Unplayed portion)
                    WaveformShape(magnitudes: magnitudes, minHeight: minHeight)
                        .fill(Color.gray.opacity(0.3))

                    // Foreground (Played portion)
                    WaveformShape(magnitudes: magnitudes, minHeight: minHeight)
                        .fill(Defaults[.sliderColor] == .albumArt && Defaults[.colorExtractionMode] == .vibrant ? AnyShapeStyle(color.spectrogramGradient(secondary: secondaryColor)) : AnyShapeStyle(color))
                        .opacity(0.8)
                        .mask(
                            HStack {
                                RoundedRectangle(cornerRadius: minHeight / 2)
                                    .frame(width: max(0, geometry.size.width * CGFloat(progress)))
                                Spacer(minLength: 0)
                            }
                        )
                }
                .clipShape(RoundedRectangle(cornerRadius: minHeight / 2))
            }
            .onChange(of: context.date, initial: true) { _, newDate in
                smoother.update(for: newDate)
            }
        }
    }
}

private struct MagnitudeSmoother {
    private var lastDate: Date?
    private(set) var magnitudes: [Float] = Array(repeating: 0.1, count: 6)

    mutating func update(for date: Date) {
        guard lastDate != date else { return }
        let rawDt = lastDate.map { date.timeIntervalSince($0) } ?? (1.0 / 60.0)
        let dt = min(max(rawDt, 0.001), 0.1)
        lastDate = date

        let alpha = Float(1.0 - pow(0.85, dt * 60.0))
        let retain = 1.0 - alpha

        let tapMagnitudes = AudioTap.shared.getSmoothedMagnitudes()
        let barCount = Defaults[.visualizerBarCount]
        let newMags: [Float] = tapMagnitudes.count >= barCount
            ? Array(tapMagnitudes.prefix(barCount))
            : tapMagnitudes

        var smoothedMags = [Float](repeating: 0.1, count: newMags.count)
        for i in 0..<newMags.count {
            if i < magnitudes.count {
                smoothedMags[i] = magnitudes[i] * retain + newMags[i] * alpha
            } else {
                smoothedMags[i] = newMags[i]
            }
        }

        magnitudes = smoothedMags
    }
}

struct WaveformShape: Shape {
    var magnitudes: [Float]
    var minHeight: CGFloat
    
    var animatableData: AnimatableVector {
        get { AnimatableVector(values: magnitudes) }
        set { magnitudes = newValue.values }
    }
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let width = rect.width
        let height = rect.height
        
        path.move(to: CGPoint(x: 0, y: height))
        
        var expandedMags: [Float] = []
        expandedMags.append(contentsOf: magnitudes)
        expandedMags.append(contentsOf: magnitudes.reversed())
        
        let count = expandedMags.count
        let step = width / CGFloat(max(1, count - 1))
        
        for i in 0..<count {
            let mag = expandedMags[i]
            let scaledMag = max(0.0, min(1.0, CGFloat(mag) * 1.5))
            
            let thickness = max(minHeight, height * scaledMag)
            let y = height - thickness
            let x = CGFloat(i) * step
            
            if i == 0 {
                path.addLine(to: CGPoint(x: x, y: y))
            } else {
                let prevMag = expandedMags[i - 1]
                let prevScaledMag = max(0.0, min(1.0, CGFloat(prevMag) * 1.5))
                let prevThickness = max(minHeight, height * prevScaledMag)
                let prevY = height - prevThickness
                let prevX = CGFloat(i - 1) * step
                
                let control1 = CGPoint(x: prevX + step / 2, y: prevY)
                let control2 = CGPoint(x: prevX + step / 2, y: y)
                
                path.addCurve(to: CGPoint(x: x, y: y), control1: control1, control2: control2)
            }
        }
        
        path.addLine(to: CGPoint(x: width, y: height))
        path.closeSubpath()
        return path
    }
}

struct AnimatableVector: VectorArithmetic {
    var values: [Float]
    
    mutating func scale(by rhs: Double) {
        values = values.map { $0 * Float(rhs) }
    }
    
    var magnitudeSquared: Double {
        Double(values.reduce(0) { $0 + $1 * $1 })
    }
    
    static var zero: AnimatableVector {
        AnimatableVector(values: [])
    }
    
    static func + (lhs: AnimatableVector, rhs: AnimatableVector) -> AnimatableVector {
        let count = max(lhs.values.count, rhs.values.count)
        var result = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let l = i < lhs.values.count ? lhs.values[i] : 0
            let r = i < rhs.values.count ? rhs.values[i] : 0
            result[i] = l + r
        }
        return AnimatableVector(values: result)
    }
    
    static func - (lhs: AnimatableVector, rhs: AnimatableVector) -> AnimatableVector {
        let count = max(lhs.values.count, rhs.values.count)
        var result = [Float](repeating: 0, count: count)
        for i in 0..<count {
            let l = i < lhs.values.count ? lhs.values[i] : 0
            let r = i < rhs.values.count ? rhs.values[i] : 0
            result[i] = l - r
        }
        return AnimatableVector(values: result)
    }
}
