import SwiftUI
import CasioMathCore

/// EN | VI and ? in the header of every platform.
struct LanguageAndGuideButtons: View {
    @Bindable var state: CalculatorState
    let size: CGFloat

    var body: some View {
        Button { state.lang = state.lang == .en ? .vi : .en } label: {
            chip(Text(state.lang == .en ? "EN" : "VI"))
        }
        .buttonStyle(.plain)
        .help("English / Tiếng Việt")
        .accessibilityLabel("English / Tiếng Việt")

        Button { state.openHelp() } label: { chip(Text("?")) }
            .buttonStyle(.plain)
            .help(state.t("Guide"))
            .accessibilityLabel(state.t("Guide"))
            .sheet(isPresented: $state.helpOpen) { GuideView(state: state) }
    }

    private func chip(_ text: Text) -> some View {
        let pal = state.palette
        return text
            .font(.system(size: size * 0.46, weight: .heavy, design: .rounded))
            .foregroundStyle(pal.isLight ? pal.brandMain : .white.opacity(0.85))
            .frame(width: size, height: size)
            .background(pal.isLight ? Color.black.opacity(0.06) : Color.white.opacity(0.12))
            .clipShape(Circle())
    }
}

/// The guide opens at the topic of the screen it was called from.
struct GuideView: View {
    @Bindable var state: CalculatorState

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(state.t("Guide")).font(.headline)
                Spacer()
                Button(state.t("Close")) { state.helpOpen = false }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(14)
            Divider()
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 10) {
                        ForEach(Guide.topics, id: \.id) { topic in
                            DisclosureGroup(isExpanded: isOpen(topic.id)) {
                                content(topic).padding(.top, 6)
                            } label: {
                                Text(topic.title.text(state.lang)).font(.system(size: 15, weight: .semibold))
                            }
                            .id(topic.id)
                            Divider()
                        }
                    }
                    .padding(14)
                }
                .onAppear { proxy.scrollTo(state.guideTopic, anchor: .top) }
            }
        }
        #if os(macOS)
        .frame(width: 370, height: 560)
        #endif
    }

    private func isOpen(_ id: String) -> Binding<Bool> {
        Binding(get: { state.helpTopicsOpen.contains(id) }, set: { if $0 { state.helpTopicsOpen.insert(id) } else { state.helpTopicsOpen.remove(id) } })
    }

    private func content(_ topic: GuideTopic) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(topic.examples, id: \.keys) { ex in
                VStack(alignment: .leading, spacing: 5) {
                    Text(ex.about.text(state.lang))
                    KeyFlow {
                        ForEach(Array(ex.keys.split(separator: " ").enumerated()), id: \.offset) { _, k in
                            Text(Guide.captions[String(k)] ?? String(k))
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(Color.primary.opacity(0.1))
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        Text("→ \(state.t(ex.out))").font(.system(size: 13, weight: .bold)).padding(.vertical, 2)
                    }
                }
            }
            ForEach(topic.notes, id: \.en) { Text($0.text(state.lang)) }
        }
        .font(.system(size: 13))
        .frame(maxWidth: .infinity, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Key caps in a row that wraps.
private struct KeyFlow: Layout {
    private let gap: CGFloat = 4

    private func arrange(_ width: CGFloat, _ subviews: Subviews) -> (points: [CGPoint], size: CGSize) {
        var points: [CGPoint] = []
        var x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, widest: CGFloat = 0
        for s in subviews.map({ $0.sizeThatFits(.unspecified) }) {
            if x > 0 && x + s.width > width { x = 0; y += line + gap; line = 0 }
            points.append(CGPoint(x: x, y: y))
            x += s.width + gap
            line = max(line, s.height)
            widest = max(widest, x - gap)
        }
        return (points, CGSize(width: widest, height: y + line))
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(proposal.width ?? .infinity, subviews).size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (p, v) in zip(arrange(bounds.width, subviews).points, subviews) {
            v.place(at: CGPoint(x: bounds.minX + p.x, y: bounds.minY + p.y), proposal: .unspecified)
        }
    }
}
