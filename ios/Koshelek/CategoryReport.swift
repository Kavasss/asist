import SwiftUI

/// Отчёт по категориям: круговая диаграмма + цветные полосы с процентами.
struct CategoryReport: View {
    let slices: [(Category, Double)]
    let total: Double
    let currency: String

    static let colors: [Color] = [
        Color(red: 0.36, green: 0.61, blue: 0.78),   // голубой
        Color(red: 0.61, green: 0.42, blue: 0.78),   // фиолетовый
        Color(red: 0.81, green: 0.37, blue: 0.51),   // розовый
        Color(red: 0.79, green: 0.63, blue: 0.25),   // золотой
        Color(red: 0.48, green: 0.67, blue: 0.28),   // зелёный
        Color(red: 0.25, green: 0.70, blue: 0.66),   // бирюзовый
        Color(red: 0.89, green: 0.50, blue: 0.27),   // оранжевый
        Color(red: 0.42, green: 0.48, blue: 0.85),   // индиго
        Color(red: 0.70, green: 0.45, blue: 0.35),   // коричневый
        Color(red: 0.55, green: 0.58, blue: 0.62),   // серый
    ]
    static func color(_ i: Int) -> Color { colors[i % colors.count] }

    @State private var appear = false

    private func fraction(_ v: Double) -> Double { v / max(total, 0.0001) }

    var body: some View {
        VStack(spacing: 14) {
            VStack(spacing: 2) {
                Text(tr("Всего")).font(.caption).foregroundColor(.secondary)
                Text(Fmt.money(total, currency)).font(.title2.weight(.semibold))
            }
            pie
                .frame(width: 190, height: 190)
                .padding(.vertical, 4)
            VStack(spacing: 8) {
                ForEach(Array(slices.enumerated()), id: \.offset) { i, item in
                    bar(i, item.0, item.1)
                }
            }
            .padding(.horizontal, 14)
        }
        .onAppear { withAnimation(.easeOut(duration: 0.7)) { appear = true } }
    }

    private var pie: some View {
        GeometryReader { geo in
            pieContent(size: geo.size)
        }
    }

    private func pieContent(size: CGSize) -> some View {
        let angles = startAngles()
        let r = min(size.width, size.height) / 2
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        return ZStack {
            ForEach(0..<slices.count, id: \.self) { i in
                sliceView(i, start: angles[i])
            }
            ForEach(0..<slices.count, id: \.self) { i in
                sliceLabel(i, start: angles[i], r: r, center: center)
            }
        }
        .shadow(color: .black.opacity(0.35), radius: 10, y: 4)
    }

    private func sliceView(_ i: Int, start: Double) -> some View {
        let p: Double = appear ? 1 : 0
        let sweep: Double = fraction(slices[i].1) * 360
        let a0: Double = start * p - 90
        let a1: Double = (start + sweep) * p - 90
        let line: CGFloat = slices.count > 1 ? 1.5 : 0
        return PieSlice(start: .degrees(a0), end: .degrees(a1))
            .fill(Self.color(i))
            .overlay(PieSlice(start: .degrees(a0), end: .degrees(a1))
                .stroke(Color.white.opacity(0.9), lineWidth: line))
    }

    @ViewBuilder
    private func sliceLabel(_ i: Int, start: Double, r: CGFloat, center: CGPoint) -> some View {
        let f: Double = fraction(slices[i].1)
        if f >= 0.07 {
            let mid: Double = (start + f * 180 - 90) * Double.pi / 180
            let dist: CGFloat = slices.count == 1 ? 0 : r * 0.62
            let x: CGFloat = center.x + CGFloat(cos(mid)) * dist
            let y: CGFloat = center.y + CGFloat(sin(mid)) * dist
            Text(tr(slices[i].0.name))
                .font(.caption.weight(.medium))
                .foregroundColor(.white)
                .shadow(color: .black.opacity(0.4), radius: 2)
                .lineLimit(1)
                .frame(maxWidth: r * 0.9)
                .position(x: x, y: y)
                .opacity(appear ? 1 : 0)
        }
    }

    private func startAngles() -> [Double] {
        var acc = 0.0
        return slices.map { item in
            defer { acc += fraction(item.1) * 360 }
            return acc
        }
    }

    private func bar(_ i: Int, _ cat: Category, _ value: Double) -> some View {
        let f = fraction(value)
        return HStack(spacing: 10) {
            Text(cat.icon).font(.title3)
            Text(tr(cat.name)).lineLimit(1)
            Spacer(minLength: 8)
            Text("\(Int((f * 100).rounded()))%")
                .frame(width: 48, alignment: .trailing)
            Text(Fmt.money(value, currency))
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .frame(minWidth: 80, alignment: .trailing)
        }
        .font(.body.weight(.medium))
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .frame(height: 46)
        .background(alignment: .leading) {
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Color.white.opacity(0.06)
                    Self.color(i).opacity(0.85)
                        .frame(width: max(14, geo.size.width * f * (appear ? 1 : 0)))
                }
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous)
            .stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
}

struct PieSlice: Shape {
    var start: Angle
    var end: Angle

    var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(start.degrees, end.degrees) }
        set { start = .degrees(newValue.first); end = .degrees(newValue.second) }
    }

    func path(in rect: CGRect) -> Path {
        let c = CGPoint(x: rect.midX, y: rect.midY)
        let r = min(rect.width, rect.height) / 2
        var p = Path()
        if end.degrees - start.degrees >= 359.99 {
            p.addEllipse(in: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            return p
        }
        p.move(to: c)
        p.addArc(center: c, radius: r, startAngle: start, endAngle: end, clockwise: false)
        p.closeSubpath()
        return p
    }
}
