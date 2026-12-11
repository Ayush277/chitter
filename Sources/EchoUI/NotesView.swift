import SwiftUI
import EchoCore
import EchoNotes

// MARK: anchors for the thread
struct ThreadAnchors: Equatable {
    var lines: [Int: Anchor<CGRect>] = [:]
    var items: [String: Anchor<CGRect>] = [:]
}
struct ThreadKey: PreferenceKey {
    static let defaultValue = ThreadAnchors()
    static func reduce(value: inout ThreadAnchors, nextValue: () -> ThreadAnchors) {
        let n = nextValue(); value.lines.merge(n.lines) { $1 }; value.items.merge(n.items) { $1 }
    }
}

public struct NotesView: View {
    @ObservedObject var vm: NotesViewModel
    @FocusState private var searchFocused: Bool
    public init(vm: NotesViewModel) { self.vm = vm }

    var bg: Color { Tokens.ink.color }
    var surface: Color { Tokens.panel.color }
    var fg: Color { Tokens.cream.color }

    public var body: some View {
        HStack(spacing: 0) {
            Spool(vm: vm, searchFocused: $searchFocused, surface: surface, fg: fg).frame(width: 230)
            Divider()
            HStack(spacing: 0) {
                Warp(vm: vm, fg: fg, surface: surface)
                Divider()
                Weft(vm: vm, fg: fg, surface: surface).frame(width: 360)
            }
            .overlayPreferenceValue(ThreadKey.self) { a in
                GeometryReader { geo in ThreadOverlay(vm: vm, anchors: a, geo: geo) }.allowsHitTesting(false)
            }
        }
        .background(bg)
        .frame(minWidth: 1000, minHeight: 600)
        .popRoot()
        .background(Button("Find") { searchFocused = true }.keyboardShortcut("f", modifiers: .command).opacity(0).accessibilityHidden(true))
        .onAppear { vm.startAutoRefresh(); vm.refreshEngineLabel() }
        .onDisappear { vm.stopAutoRefresh() }
    }
}

// MARK: Spool (left)
struct Spool: View {
    @ObservedObject var vm: NotesViewModel
    var searchFocused: FocusState<Bool>.Binding
    let surface: Color, fg: Color
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Mascot().frame(width: 42, height: 35)
                Text("CHITTER").font(.display(21)).tracking(-0.6)
            }.accessibilityElement(children: .combine)
            TextField("Search all meetings", text: $vm.searchText)
                .popField()
                .overlay(Capsule(style: .circular).strokeBorder(Tokens.pink.color.opacity(searchFocused.wrappedValue ? 1 : 0), lineWidth: 1.5).allowsHitTesting(false))
                .focused(searchFocused)
                .accessibilityLabel("Search all meetings")
            if !vm.hits.isEmpty {
                Text("\(vm.hits.count) matches").font(.caption).foregroundStyle(fg.opacity(0.7))
                List(vm.hits.indices, id: \.self) { i in
                    let h = vm.hits[i]
                    Button { vm.open(hit: h) } label: {
                        VStack(alignment: .leading) {
                            Text(h.text).lineLimit(2).font(.callout)
                            Text("\(h.meetingID.prefix(10)) · L\(h.lineID)\(h.fuzzy ? " · close match" : "")").font(.caption2).foregroundStyle(.secondary)
                        }
                    }.buttonStyle(.plain).accessibilityLabel("Match in line \(h.lineID): \(h.text)")
                }.listStyle(.plain).scrollContentBackground(.hidden)
            } else {
                PopLabel("Meetings").padding(.top, 4)
                List {
                    ForEach(vm.meetings, id: \.id) { m in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(m.title).font(.system(.body).weight(.bold))
                            Text(m.startedAt.formatted(date: .abbreviated, time: .shortened)).font(.caption).opacity(0.7)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12).padding(.vertical, 9)
                        .foregroundStyle(vm.selectedID == m.id ? Tokens.ink.color : Tokens.cream.color)
                        .background(RoundedRectangle(cornerRadius: Tokens.Radius.small, style: .continuous)
                            .fill(vm.selectedID == m.id ? Tokens.pink.color : Tokens.raised.color))
                        .contentShape(Rectangle())
                        .onTapGesture { vm.selectedID = m.id }
                        .listRowSeparator(.hidden).listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets(top: 3, leading: 0, bottom: 3, trailing: 0))
                        .accessibilityElement(children: .combine)
                        .accessibilityAddTraits(vm.selectedID == m.id ? [.isButton, .isSelected] : .isButton)
                        .accessibilityAction { vm.selectedID = m.id }
                    }
                }.listStyle(.plain).scrollContentBackground(.hidden)
            }
        }
        .padding(12)
        .background(surface)
    }
}

// MARK: Warp (transcript)
struct Warp: View {
    @ObservedObject var vm: NotesViewModel
    let fg: Color, surface: Color
    var body: some View {
        VStack(spacing: 0) {
            PopSegmented("Transcript shows both languages, the translation, or the original",
                          options: SubtitleMode.allCases.map { ($0, $0.label) }, selection: $vm.transcriptMode)
                .frame(maxWidth: 340).padding(.top, 10)
            list
        }
    }
    var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if vm.segments.isEmpty {
                        Text("Nothing here yet. Start listening with ⌃⌥R, or play the sample from the menu.")
                            .foregroundStyle(fg.opacity(0.7)).padding(24)
                    }
                    ForEach(vm.segments) { s in
                        WarpRow(seg: s, active: vm.activeLines.contains(s.id), fg: fg, big: vm.accessibilityMode, mode: vm.transcriptMode)
                            .id(s.id)
                            .anchorPreference(key: ThreadKey.self, value: .bounds) { ThreadAnchors(lines: [s.id: $0]) }
                    }
                }.padding(.vertical, 12)
            }
            .onChange(of: vm.scrollTarget) { _, target in
                guard let target else { return }
                withAnimation(.easeInOut(duration: 0.25)) { proxy.scrollTo(target, anchor: .center) }
                vm.scrollTarget = nil
            }
        }
        .accessibilityLabel("Transcript")
    }
}

struct WarpRow: View {
    let seg: Segment, active: Bool, fg: Color, big: Bool
    var mode: SubtitleMode = .both
    var body: some View {
        let thread = Tokens.thread(seg.speaker)
        HStack(alignment: .top, spacing: 10) {
            VStack(spacing: 2) {   // the speaker "thread" gutter (shape + colour, never colour alone)
                Text(Tokens.speakerInitial(seg.speaker)).font(.system(size: 10, weight: .bold, design: .default))
                    .foregroundStyle(Tokens.ink.color).frame(width: 18, height: 18)
                    .background(Circle().fill(thread.color))
                Capsule(style: .circular).fill(thread.color.opacity(0.8)).frame(width: 3)
            }.frame(width: 22)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text("L\(seg.id)").font(.system(.caption, design: .monospaced)).foregroundStyle(fg.opacity(0.6))
                    Text(Exporter.timeLabel(seg.start)).font(.system(.caption, design: .monospaced)).foregroundStyle(fg.opacity(0.5))
                    if seg.interpreted == true { InterpretedTag() }
                }
                let shown = mode.visible(original: seg.text, translation: seg.translation)
                if let original = shown.original {
                    Text(original).font(.system(size: big ? 22 : 14))
                        .underline(seg.confidence.map { $0 < 0.6 } ?? false, pattern: .dot, color: Tokens.red.color)
                        .foregroundStyle(fg)
                }
                if let t = shown.translation {
                    Text(t).font(.system(size: big ? 22 : 14, weight: .semibold)).foregroundStyle(Tokens.lime.color)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 14).padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: Tokens.Radius.small, style: .continuous)
            .fill(active ? Tokens.pink.color.opacity(0.17) : Color.clear))
        .overlay(RoundedRectangle(cornerRadius: Tokens.Radius.small, style: .continuous)
            .strokeBorder(Tokens.pink.color.opacity(active ? 1 : 0), lineWidth: 2).allowsHitTesting(false))
        .padding(.horizontal, 8)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Line \(seg.id), speaker \(Tokens.speakerInitial(seg.speaker)): \(seg.text)")
    }
}

struct InterpretedTag: View {
    var body: some View {
        Text("You · Interpreted").font(.caption2.weight(.semibold))
            .padding(.horizontal, 6).padding(.vertical, 1)
            .foregroundStyle(Tokens.ink.color)
            .background(Capsule(style: .circular).fill(Tokens.lime.color))
    }
}

extension Exporter { static func timeLabel(_ t: TimeInterval) -> String { String(format: "%02d:%02d", Int(t) / 60, Int(t) % 60) } }

// MARK: Weft (notes)
struct Weft: View {
    @ObservedObject var vm: NotesViewModel
    let fg: Color, surface: Color
    @FocusState private var focused: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                HStack {
                    Button(vm.isGenerating ? "Writing notes…" : "Write notes") { vm.generateNotes() }
                        .buttonStyle(PopButtonStyle(prominent: true))
                        .disabled(vm.isGenerating || vm.segments.isEmpty).keyboardShortcut("g", modifiers: .command)
                        .accessibilityHint("Creates a summary, decisions and action items from the transcript")
                    Button("Copy as Markdown") {
                        NSPasteboard.general.clearContents(); NSPasteboard.general.setString(vm.markdown(), forType: .string)
                    }.accessibilityLabel("Copy meeting as Markdown")
                    Menu("Export") {
                        Button("Markdown…") { Exports.save(vm, .markdown) }
                        Button("Subtitles (SRT)…") { Exports.save(vm, .srt) }
                        Button("Word (DOCX)…") { Exports.save(vm, .docx) }
                    }.accessibilityLabel("Export meeting")
                }
                if !vm.engineName.isEmpty { Text("Notes engine: \(vm.engineName)").font(.caption).foregroundStyle(fg.opacity(0.65)) }
                if let n = vm.notes, !n.isEmpty {
                    if !n.summary.isEmpty { section("Summary") { Text(n.summary).font(.body).foregroundStyle(fg) } }
                    if !n.decisions.isEmpty {
                        section("Decisions") { ForEach(Array(n.decisions.enumerated()), id: \.offset) { i, d in
                            item(id: "d\(i)", text: d.text, lines: d.lines, meta: nil) } }
                    }
                    if !n.actions.isEmpty {
                        section("Action items") { ForEach(Array(n.actions.enumerated()), id: \.offset) { i, a in
                            item(id: "a\(i)", text: a.text, lines: a.lines, meta: [a.owner, a.due.map { "due \($0)" }].compactMap { $0 }.joined(separator: " · ")) } }
                    }
                    if !n.topics.isEmpty { section("Topics") { Text(n.topics.joined(separator: " · ")).foregroundStyle(fg) } }
                    if !n.glossary.isEmpty { section("Glossary") { ForEach(n.glossary, id: \.term) { g in
                        (Text(g.term).bold() + Text(" — \(g.meaning)")).foregroundStyle(fg).font(.callout) } } }
                } else {
                    Text("No notes yet. “Write notes” turns the transcript into a summary, decisions and action items. Hover one to pull its thread to the source line.")
                        .foregroundStyle(fg.opacity(0.7)).font(.callout)
                }
            }.padding(16)
        }
        .background(surface.opacity(0.5))
        .onChange(of: focused) { _, f in    // keyboard users get the same thread as hover
            guard let f else { if !vm.pinned { vm.hover(nil) }; return }
            vm.hover(linesFor(f))
        }
    }

    func linesFor(_ id: String) -> [Int]? {
        guard let n = vm.notes, let i = Int(id.dropFirst()) else { return nil }
        return id.hasPrefix("d") ? (i < n.decisions.count ? n.decisions[i].lines : nil) : (i < n.actions.count ? n.actions[i].lines : nil)
    }

    func section<C: View>(_ title: String, @ViewBuilder _ content: () -> C) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.display(20)).tracking(-0.4).foregroundStyle(fg).accessibilityAddTraits(.isHeader)
            content()
        }
    }

    func item(id: String, text: String, lines: [Int], meta: String?) -> some View {
        let on = vm.activeLines == lines
        let decision = id.hasPrefix("d")
        // Decisions are cream cards, actions dark ones; whichever is pulled turns pink.
        let dark = !on && !decision
        return Button { vm.click(lines) } label: {
            VStack(alignment: .leading, spacing: 5) {
                Text(text).font(.system(.body).weight(.semibold)).multilineTextAlignment(.leading)
                    .foregroundStyle(dark ? fg : Tokens.ink.color)
                HStack(spacing: 6) {
                    if let meta, !meta.isEmpty { Text(meta).font(.caption.weight(.semibold)).foregroundStyle(dark ? Tokens.lime.color : Tokens.ink.color) }
                    Text(lines.map { "L\($0)" }.joined(separator: " ")).font(.system(.caption2, design: .monospaced))
                        .foregroundStyle(dark ? Tokens.muted.color : on ? Tokens.ink.color : Tokens.pinkDeep.color)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .popCard(on ? Tokens.pink.color : decision ? Tokens.cream.color : Tokens.raised.color, radius: Tokens.Radius.small,
                     edge: dark ? Tokens.lime.color.opacity(0.55) : Tokens.ink.color, lineWidth: 1.5, pop: true)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .focused($focused, equals: id)
        .onHover { inside in inside ? vm.hover(lines) : vm.hover(nil) }
        .anchorPreference(key: ThreadKey.self, value: .bounds) { ThreadAnchors(items: [id: $0]) }
        .accessibilityLabel("\(text). Supported by line \(lines.map(String.init).joined(separator: ", "))")
        .accessibilityHint("Shows the source line in the transcript")
        .contextMenu { Button("Clear highlight") { vm.clearPin() } }
    }
}

// MARK: the pulled thread
struct ThreadOverlay: View {
    @ObservedObject var vm: NotesViewModel
    let anchors: ThreadAnchors
    let geo: GeometryProxy
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private var progress: CGFloat { vm.threadProgress }

    var activeItemID: String? {
        guard let n = vm.notes, !vm.activeLines.isEmpty else { return nil }
        if let i = n.decisions.firstIndex(where: { $0.lines == vm.activeLines }) { return "d\(i)" }
        if let i = n.actions.firstIndex(where: { $0.lines == vm.activeLines }) { return "a\(i)" }
        return nil
    }

    var body: some View {
        ZStack {
            if let id = activeItemID, let item = anchors.items[id].map({ geo[$0] }) {
                ForEach(vm.activeLines, id: \.self) { line in
                    if let a = anchors.lines[line] {
                        let r = geo[a]
                        ThreadShape(from: CGPoint(x: item.minX, y: item.midY), to: CGPoint(x: r.maxX - 6, y: r.midY))
                            .trim(from: 0, to: progress)
                            .stroke(Tokens.pink.color, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                    }
                }
            }
        }
        .onChange(of: vm.activeLines) { _, new in
            guard !new.isEmpty else { return }
            if reduceMotion { vm.threadProgress = 1 }                       // Reduced Motion: instant highlight, no animation
            else { vm.threadProgress = 0; withAnimation(.easeOut(duration: 0.25)) { vm.threadProgress = 1 } }   // 250 ms ease-out (spec §4.5)
        }
    }
}

struct ThreadShape: Shape {
    var from: CGPoint, to: CGPoint
    func path(in rect: CGRect) -> Path {
        var p = Path(); p.move(to: from)
        let dx = max(60, abs(from.x - to.x) * 0.5)
        p.addCurve(to: to, control1: CGPoint(x: from.x - dx, y: from.y), control2: CGPoint(x: to.x + dx, y: to.y))
        return p
    }
}
