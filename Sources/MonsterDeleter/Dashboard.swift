import SwiftUI

struct Dashboard: View {
    let session: Session
    let choose: () -> Void
    let receive: ([URL]) -> Void
    let clear: () -> Void
    let confirm: () -> Void

    @State private var isDropTarget = false

    var body: some View {
        VStack(alignment: .leading, spacing: 21) {
            header
            hero
            controls
            Spacer(minLength: 0)
            Label("访达右键 → 服务 → 召唤怪兽摧毁", systemImage: "cursorarrow.click.2")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Palette.textMuted)
                .padding(.top, 1)
        }
        .padding(.horizontal, 28)
        .padding(.vertical, 25)
        .frame(width: 500, height: 504)
        .foregroundStyle(Palette.ivory)
        .background(Palette.ink.gradient)
        .preferredColorScheme(.dark)
        .dropDestination(for: URL.self) { urls, _ in
            receive(urls)
            return !urls.isEmpty
        } isTargeted: { isDropTarget = $0 }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("MonsterDeleter")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .tracking(-1.1)
                    .accessibilityAddTraits(.isHeader)
                Text("让怪兽把文件踢进废纸篓。")
                    .font(.system(size: 13))
                    .foregroundStyle(Palette.textMuted)
            }
            Spacer()
            Toggle("音效", isOn: Binding(get: { session.soundEnabled }, set: { session.soundEnabled = $0 }))
                .toggleStyle(.switch)
                .controlSize(.mini)
                .font(.system(size: 11, weight: .medium))
                .tint(Palette.mint)
                .padding(.top, 9)
        }
    }

    private var hero: some View {
        ZStack {
            GeometryReader { proxy in
                let size = proxy.size
                RadialGradient(colors: [Color(red: 0.19, green: 0.38, blue: 0.32), Palette.deep],
                               center: UnitPoint(x: 0.53, y: 0.48), startRadius: 1, endRadius: 244)

                ForEach(0..<3) { band in
                    Circle()
                        .strokeBorder(Palette.mint.opacity(0.11), lineWidth: 1)
                        .frame(width: CGFloat(120 + band * 41), height: CGFloat(120 + band * 41))
                        .position(x: size.width * 0.53, y: size.height * 0.52)
                }

                Canvas { context, surface in
                    let glints = [(0.25, 0.34, 8.0), (0.72, 0.23, 12.0), (0.82, 0.67, 7.0), (0.18, 0.62, 4.0)]
                    for (x, y, radius) in glints {
                        let point = CGPoint(x: surface.width * x, y: surface.height * y)
                        context.fill(MonsterArt.star(at: point, radius: radius), with: .color(Palette.mint.opacity(0.64)))
                    }
                }

                Ellipse()
                    .fill(Palette.ink.opacity(0.55))
                    .frame(width: 156, height: 19)
                    .position(x: size.width * 0.55, y: size.height * 0.81)
                MonsterMascot()
                    .frame(width: 215, height: 170)
                    .position(x: size.width * 0.53, y: size.height * 0.41)
            }
            .accessibilityHidden(true)

            if isDropTarget {
                RoundedRectangle(cornerRadius: 17)
                    .fill(Palette.ink.opacity(0.88))
                Label("松开以选取", systemImage: "arrow.down.to.line")
                    .font(.system(size: 19, weight: .semibold, design: .rounded))
                    .foregroundStyle(Palette.mint)
            }
        }
        .frame(height: 174)
        .clipShape(RoundedRectangle(cornerRadius: 17))
        .overlay(RoundedRectangle(cornerRadius: 17).strokeBorder(Palette.mint.opacity(isDropTarget ? 0.75 : 0.16)))
    }

    @ViewBuilder private var controls: some View {
        if let target = session.target {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: target.isDirectory ? "folder.fill" : "doc.fill")
                        .font(.system(size: 17, weight: .medium))
                        .foregroundStyle(Palette.mint)
                        .frame(width: 34, height: 34)
                        .background(Palette.mint.opacity(0.10), in: RoundedRectangle(cornerRadius: 8))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(target.name).font(.system(size: 14, weight: .semibold)).lineLimit(1)
                        Text(target.url.deletingLastPathComponent().path)
                            .font(.system(size: 11))
                            .foregroundStyle(Palette.textMuted)
                            .lineLimit(1)
                            .truncationMode(.middle)
                    }
                    Spacer(minLength: 0)
                }
                .padding(9)
                .padding(.horizontal, 2)
                .background(Palette.deep, in: RoundedRectangle(cornerRadius: 11))

                HStack(spacing: 11) {
                    Button("取消", action: clear)
                        .buttonStyle(MonsterButtonStyle(prominent: false))
                        .keyboardShortcut(.cancelAction)
                    Button(action: confirm) {
                        Label("移到废纸篓", systemImage: "bolt.fill")
                    }
                    .buttonStyle(MonsterButtonStyle(prominent: true))
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 12) {
                Button(action: choose) {
                    Label("选取文件或文件夹…", systemImage: "plus")
                }
                .buttonStyle(MonsterButtonStyle(prominent: true))

                if let notice = session.notice {
                    Label(notice.text, systemImage: notice.symbol)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(notice.color)
                        .lineLimit(2)
                        .accessibilityIdentifier("operation-result")
                } else {
                    Text("也可以从访达拖入一个项目。")
                        .font(.system(size: 12))
                        .foregroundStyle(Palette.textMuted)
                }
            }
        }
    }
}

struct MonsterButtonStyle: ButtonStyle {
    let prominent: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(prominent ? Palette.ink : Palette.ivory)
            .frame(maxWidth: prominent ? .infinity : 93, minHeight: 42)
            .background(prominent ? Palette.mint : Palette.deep, in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Palette.mint.opacity(prominent ? 0 : 0.17)))
            .opacity(configuration.isPressed ? 0.76 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 10))
    }
}
