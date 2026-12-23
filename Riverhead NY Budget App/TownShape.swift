//
//  TownShape.swift
//  Riverhead NY Budget App
//
//  The Town of Riverhead as a shape: its outline, and its preserved farmland,
//  read from the two County map files the website draws its own map with
//  (web/public/data/geo, built by etl/build_town_shape.py). The daily sync
//  copies both. It is a picture of the place, used behind headings and on the
//  home screen; nothing is measured from it.
//

import SwiftUI

struct TownShape: Shape {
    /// One of the website's shape files: an SVG path of absolute whole-number
    /// moves and lines ("M1 141L8 142Z"), and the size of the box it is drawn in.
    struct File: Decodable, Sendable {
        let width: Double
        let height: Double
        let path: String
    }

    /// Each closed ring's points, in the file's own units.
    let rings: [[CGPoint]]
    let size: CGSize

    /// The Town's edge.
    static let outline = TownShape(named: "riverhead-outline")
    /// The farmland whose development rights have been bought or restricted,
    /// drawn to the same box as the outline.
    static let farmland = TownShape(named: "riverhead-farmland-shape")

    init(_ file: File) {
        rings = Self.rings(in: file.path)
        size = CGSize(width: file.width, height: file.height)
    }

    /// A bundled file. An empty shape if the bundle lacks it, so a missing map
    /// costs a picture and nothing else.
    init(named name: String) {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "BudgetHistory")
                ?? Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(File.self, from: data) else {
            self.init(File(width: 1_000, height: 510, path: ""))
            return
        }
        self.init(file)
    }

    var aspectRatio: CGFloat { size.width / size.height }

    static func rings(in path: String) -> [[CGPoint]] {
        path.split(separator: "M").map { ring in
            ring.split(whereSeparator: { $0 == "L" || $0 == "Z" }).compactMap { pair in
                let numbers = pair.split(separator: " ").compactMap { Double($0) }
                return numbers.count == 2 ? CGPoint(x: numbers[0], y: numbers[1]) : nil
            }
        }
    }

    /// The shape at the largest size that fits `rect`, centred in it.
    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width / size.width, rect.height / size.height)
        let left = rect.midX - size.width * scale / 2
        let top = rect.midY - size.height * scale / 2
        var path = Path()
        for ring in rings {
            path.addLines(ring.map { CGPoint(x: left + $0.x * scale, y: top + $0.y * scale) })
            path.closeSubpath()
        }
        return path
    }
}

/// The Town with its preserved farmland in green, for a navy background, as the
/// website's home page draws it.
struct TownMap: View {
    var body: some View {
        ZStack {
            TownShape.outline.fill(Color.white.opacity(0.09))
            TownShape.farmland.fill(Color(uiColor: UIColor(webHex: 0x7DBB8F)))
            TownShape.outline.stroke(Color(uiColor: UIColor(webHex: 0xBCD6EA)), style: StrokeStyle(lineWidth: 1.2, lineJoin: .round))
        }
        .aspectRatio(TownShape.outline.aspectRatio, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Map of the Town of Riverhead with its preserved farmland in green, most of it in the center and east of the Town")
    }
}

private struct TownHeaderStyle: ViewModifier {
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: RiverheadTheme.Radius.hero, style: .continuous)

        return content
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(alignment: .bottomTrailing) {
                TownShape.outline
                    .fill(Color.white.opacity(0.07))
                    .aspectRatio(TownShape.outline.aspectRatio, contentMode: .fit)
                    .frame(maxWidth: 260)
                    .offset(x: 28, y: 14)
                    .accessibilityHidden(true)
            }
            .background(RiverheadTheme.headerFill)
            .clipShape(shape)
    }
}

extension View {
    /// A tab's or a tool's heading: white text on navy, with the Town's outline
    /// faint behind it, as the website's page headers carry it.
    func townHeader() -> some View {
        modifier(TownHeaderStyle())
    }
}
