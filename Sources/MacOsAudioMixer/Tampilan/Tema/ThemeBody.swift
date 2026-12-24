import MixerCore
import SwiftUI

/// Warna & ukuran dasar tiap tema. Isi kolomnya ada di file *Strip.swift masing-masing.
extension Theme {
    /// nil = ikut mode terang/gelap macOS.
    var colorScheme: ColorScheme? {
        switch self {
        case .warna, .konsol, .led: .dark
        case .hifi: .light
        case .kaca, .ringkas: nil
        }
    }

    var text: Color {
        switch self {
        case .warna: Color(hex: 0xF3F4F6)
        case .konsol: Color(hex: 0xE4E0D8)
        case .hifi: Color(hex: 0x3B342A)
        case .led: Color(hex: 0xC9D6CC)
        case .kaca, .ringkas: .primary
        }
    }

    var secondaryText: Color {
        switch self {
        case .warna: Color(hex: 0x9297A3)
        case .konsol: Color(hex: 0x9A968F)
        case .hifi: Color(hex: 0x7A6F5C)
        case .led: Color(hex: 0x7F9184)
        case .kaca, .ringkas: .secondary
        }
    }

    var divider: Color {
        switch self {
        case .warna: .white.opacity(0.08)
        case .konsol: .black
        case .hifi: Color(hex: 0xC9BEA6)
        case .led: Color(hex: 0x1C261F)
        case .kaca: .clear
        case .ringkas: .primary.opacity(0.1)
        }
    }

    var stripWidth: CGFloat {
        switch self {
        case .warna: 96
        case .kaca: 84
        case .konsol: 104
        case .hifi: 108
        case .led: 92
        case .ringkas: 430
        }
    }

    var spacing: CGFloat { self == .kaca ? 10 : 0 }
}

struct ThemeBackground: View {
    let theme: Theme

    var body: some View {
        switch theme {
        case .warna: Color(hex: 0x101217)
        case .konsol: Color(hex: 0x1C1D20)
        case .hifi: LinearGradient(colors: [Color(hex: 0xEFE8D9), Color(hex: 0xE2D8C3)], startPoint: .top, endPoint: .bottom)
        case .led: Color(hex: 0x060807)
        case .kaca, .ringkas: BehindWindowBlur()
        }
    }
}

struct ThemeStrip: View {
    let theme: Theme
    let channel: Channel

    var body: some View {
        switch theme {
        case .warna: WarnaStrip(channel: channel)
        case .kaca: KacaStrip(channel: channel)
        case .konsol: KonsolStrip(channel: channel)
        case .hifi: HifiStrip(channel: channel)
        case .led: LedStrip(channel: channel)
        case .ringkas: RingkasRow(channel: channel)
        }
    }
}

/// Master + semua aplikasi dalam satu tema.
struct ThemeBody: View {
    let theme: Theme
    let master: Channel?
    let apps: [Channel]
    var appsEnabled = true

    private static let maxColumns = 6
    private static let maxRows = 8

    var body: some View {
        if theme == .ringkas { rows } else { columns }
    }

    private var columns: some View {
        HStack(alignment: .top, spacing: theme.spacing) {
            if let master {
                ThemeStrip(theme: theme, channel: master).frame(width: theme.stripWidth)
                if theme != .kaca { theme.divider.frame(width: 1) }
            }
            if apps.isEmpty {
                empty.frame(minHeight: 200)
            } else if apps.count > Self.maxColumns {
                let width = CGFloat(Self.maxColumns) * (theme.stripWidth + theme.spacing)
                ScrollView(.horizontal) { appColumns }.frame(width: width)
            } else {
                appColumns
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, theme == .kaca ? 12 : 0)
        .padding(.bottom, theme == .kaca ? 12 : 0)
    }

    private var appColumns: some View {
        HStack(alignment: .top, spacing: theme.spacing) {
            ForEach(Array(apps.enumerated()), id: \.element.id) { index, app in
                ThemeStrip(theme: theme, channel: app)
                    .frame(width: theme.stripWidth)
                    .overlay(alignment: .leading) {
                        // Konsol & hi-fi punya sekat antar kolom, kayak panel beneran.
                        if index > 0, theme == .konsol || theme == .hifi { theme.divider.frame(width: 1) }
                    }
            }
        }
        .disabled(!appsEnabled)
        .compositingGroup()
        .opacity(appsEnabled ? 1 : 0.45)
    }

    private var rows: some View {
        VStack(spacing: 0) {
            if let master {
                ThemeStrip(theme: theme, channel: master)
                theme.divider.frame(height: 1).padding(.vertical, 4)
            }
            if apps.isEmpty {
                empty.frame(minHeight: 90)
            } else if apps.count > Self.maxRows {
                ScrollView { appRows }.frame(height: CGFloat(Self.maxRows) * RingkasRow.height)
            } else {
                appRows
            }
        }
        .frame(width: theme.stripWidth)
        .padding(.vertical, 6)
    }

    private var appRows: some View {
        VStack(spacing: 0) {
            ForEach(apps) { ThemeStrip(theme: theme, channel: $0) }
        }
        .disabled(!appsEnabled)
        .compositingGroup()
        .opacity(appsEnabled ? 1 : 0.45)
    }

    private var empty: some View {
        VStack(spacing: 6) {
            Image(systemName: "speaker.zzz").font(.title2)
            Text("Belum ada aplikasi yang bunyi").font(.callout)
        }
        .foregroundStyle(theme.secondaryText)
        .frame(minWidth: 230, maxWidth: .infinity, maxHeight: .infinity)
    }
}
