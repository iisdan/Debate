import SwiftUI

struct ArgumentMap: View {
    let nodes: [Argument]
    let select: (UUID) -> Void
    private let width: CGFloat = 230
    private let height: CGFloat = 90

    private var levels: [[Argument]] {
        var seen = Set<UUID>()
        var current = nodes.filter { $0.parent == nil }
        var result: [[Argument]] = []
        while !current.isEmpty {
            result.append(current)
            seen.formUnion(current.map(\.id))
            let parents = Set(current.map(\.id))
            current = nodes.filter { node in
                !seen.contains(node.id) && node.parent.map { parents.contains($0) } == true
            }
        }
        let remaining = nodes.filter { !seen.contains($0.id) }
        if !remaining.isEmpty { result.append(remaining) }
        return result
    }

    var body: some View {
        let rows = levels
        let canvasWidth = CGFloat(max(1, rows.map(\.count).max() ?? 1)) * (width + 24) + 24
        let canvasHeight = CGFloat(max(1, rows.count)) * (height + 48) + 24
        let positions = Dictionary(rows.enumerated().flatMap { row, items in
            items.enumerated().map { col, item in
                (item.id, CGPoint(x: canvasWidth / 2 + (CGFloat(col) - CGFloat(items.count - 1) / 2) * (width + 24), y: 12 + height / 2 + CGFloat(row) * (height + 48)))
            }
        }, uniquingKeysWith: { first, _ in first })
        ZStack(alignment: .topLeading) {
            Canvas { context, _ in
                for node in nodes {
                    guard let parent = node.parent, let a = positions[parent], let b = positions[node.id] else { continue }
                    var line = Path()
                    line.move(to: CGPoint(x: a.x, y: a.y + height / 2))
                    line.addLine(to: CGPoint(x: a.x, y: (a.y + b.y) / 2))
                    line.addLine(to: CGPoint(x: b.x, y: (a.y + b.y) / 2))
                    line.addLine(to: CGPoint(x: b.x, y: b.y - height / 2))
                    context.stroke(line, with: .color(.gray.opacity(0.5)), lineWidth: 1)
                }
            }
            ForEach(nodes) { node in
                if let position = positions[node.id] {
                    Button { select(node.id) } label: {
                        Text(node.text).font(.system(size: 14)).lineLimit(3)
                            .frame(width: width - 24, height: height - 24)
                            .padding(12).background(.white)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.gray.opacity(0.35)))
                    }.buttonStyle(.plain).position(position)
                }
            }
        }.frame(width: canvasWidth, height: canvasHeight)
    }
}
