import SwiftUI
import UIKit

/// Colori presi dall'icona: carta, inchiostro e il rosso del sole in controluce.
enum Theme {
    static let paper = dynamic(light: 0xF3EEE5, dark: 0x0D0C0B)
    static let card = dynamic(light: 0xFFFDF9, dark: 0x1C1A18)
    static let ink = dynamic(light: 0x141210, dark: 0xF5EFE6)
    static let muted = dynamic(light: 0x655E55, dark: 0xA9A196)
    static let night = Color(uiColor: hex(0x141210))
    static let red = Color(uiColor: hex(0xD3201A))
    static let glow = Color(uiColor: hex(0xFFD9A8))

    static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? hex(dark) : hex(light) })
    }

    private static func hex(_ value: UInt32) -> UIColor {
        UIColor(red: CGFloat((value >> 16) & 0xFF) / 255, green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255, alpha: 1)
    }
}

/// Il segno dell'app al posto delle foto: una sagoma nera davanti a una luce colorata.
struct BacklitMark: View {
    let symbol: String
    let tint: Color
    var size: CGFloat = 64

    var body: some View {
        ZStack {
            Circle()
                .fill(RadialGradient(colors: [Theme.glow, tint], center: UnitPoint(x: 0.5, y: 0.55),
                                     startRadius: size * 0.08, endRadius: size * 0.52))
            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .bold))
                .foregroundStyle(Theme.night)
                .shadow(color: Theme.glow.opacity(0.9), radius: size * 0.03)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Scheda grande su fondo nero: apre ogni giornata e il dettaglio.
struct LeadCard: View {
    let label: String
    let title: String
    let source: String
    let date: Date
    let symbol: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(label).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.glow)
            Text(title)
                .font(.title2.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
            HStack(alignment: .bottom) {
                CardMeta(source: source, date: date, light: true)
                Spacer(minLength: 12)
                BacklitMark(symbol: symbol, tint: tint, size: 96)
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.night, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// Scheda normale: argomento, titolo, fonte e data, con il segno a destra.
struct StoryCard: View {
    let label: String
    let title: String
    let source: String
    let date: Date
    let symbol: String
    let tint: Color

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 8) {
                Text(label).font(.footnote.weight(.semibold)).foregroundStyle(Theme.muted)
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                CardMeta(source: source, date: date, light: false).padding(.top, 2)
            }
            Spacer(minLength: 0)
            BacklitMark(symbol: symbol, tint: tint, size: 60)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct CardMeta: View {
    let source: String
    let date: Date
    let light: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(source).font(.footnote.weight(.semibold)).foregroundStyle(light ? Color.white : Theme.ink)
            Text(date.formatted(.dateTime.day().month(.wide).year()))
                .font(.footnote).foregroundStyle(light ? Color.white.opacity(0.7) : Theme.muted)
        }
    }
}

struct Chip: View {
    let title: String
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .foregroundStyle(on ? Color.white : Theme.ink)
                .background(on ? Theme.red : Theme.card, in: Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(on ? .isSelected : [])
    }
}

struct DayHeader: View {
    let day: Date

    private var text: String {
        if Calendar.current.isDateInToday(day) { return "Oggi" }
        if Calendar.current.isDateInYesterday(day) { return "Ieri" }
        return day.formatted(.dateTime.weekday(.wide).day().month(.wide)).capitalizedFirst
    }

    var body: some View {
        SectionTitle(text: text)
    }
}

struct SectionTitle: View {
    let text: String

    var body: some View {
        Text(text)
            .font(.title3.weight(.bold))
            .foregroundStyle(Theme.ink)
            .padding(.top, 10)
            .accessibilityAddTraits(.isHeader)
    }
}

extension String {
    var capitalizedFirst: String { prefix(1).uppercased() + dropFirst() }
}
