//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct AnchoredScroll<ID: Hashable, Content: View>: View {
    let id: ID?
    let firstSessionID: ID?
    @ViewBuilder let content: (CGFloat) -> Content

    @State private var anchorFrame: CGRect?
    @State private var settled = false
    @State private var firstSessionFrame: CGRect?

    var body: some View {
        GeometryReader { proxy in
            let viewport = proxy.frame(in: .global)

            ScrollViewReader { proxy in
                ScrollView {
                    content(viewport.height)
                }
                .scrollIndicators(.hidden)

                .toolbar {
                    ToolbarItemGroup(placement: .bottomBar) {
                        recenterButton(in: viewport, proxy: proxy)
                    }
                }

                .task(id: id) {
                    if !settled {
                        center(with: proxy)
                    }
                }

                .onPreferenceChange(FirstSessionFrameKey.self) { firstSessionFrame = $0 }
                .onChange(of: firstSessionID) { [firstSessionID, firstSessionFrame] _ in
                    if let firstSessionID, let anchor = firstSessionFrame?.scrollAnchor(in: viewport) {
                        proxy.scrollTo(firstSessionID, anchor: anchor)
                    }
                }

                .onPreferenceChange(AnchorFrameKey.self) { frame in
                    if let frame {
                        anchorFrame = frame

                        if viewport.intersects(frame) {
                            settled = true
                        }
                    }
                }
            }

            .environment(\.scrollViewport, viewport)
            .environment(\.isScrollSettled, id == nil || settled)

            .transaction { transaction in
                if id != nil && !settled {
                    transaction.animation = nil
                }
            }
        }
    }

    @ViewBuilder
    private func recenterButton(in viewport: CGRect, proxy: ScrollViewProxy) -> some View {
        if let anchorFrame, let direction = RecenterDirection(frame: anchorFrame, viewport: viewport) {
            Button {
                withAnimation { center(with: proxy) }
            } label: {
                Image(systemName: direction.symbol)
            }
        }
    }

    private func center(with proxy: ScrollViewProxy) {
        if let id {
            proxy.scrollTo(id, anchor: .center)
        }
    }
}

extension CGRect {
    func scrollAnchor(in viewport: CGRect) -> UnitPoint? {
        guard viewport.intersects(self), viewport.height > height else {
            return nil
        }

        return UnitPoint(x: 0.5, y: (minY - viewport.minY) / (viewport.height - height))
    }
}

struct FirstSessionFrameKey: PreferenceKey {
    static let defaultValue: CGRect? = nil

    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) {
        value = nextValue() ?? value
    }
}

struct AnchorFrameKey: PreferenceKey {
    static let defaultValue: CGRect? = nil

    static func reduce(value: inout CGRect?, nextValue: () -> CGRect?) {
        value = nextValue() ?? value
    }
}

extension EnvironmentValues {
    @Entry var scrollViewport: CGRect = .infinite

    @Entry var isScrollSettled = true
}

#Preview {
    let anchor = 38

    NavigationStack {
        AnchoredScroll(id: anchor, firstSessionID: nil) { _ in
            LazyVStack(spacing: 0) {
                ForEach(0..<40, id: \.self) { row in
                    HStack {
                        Text(verbatim: "Row \(row)").monospaced()
                        Spacer()
                        if row == anchor {
                            Text(verbatim: "anchor").foregroundStyle(.tint).font(.sansCaption)
                        }
                    }

                    .padding()
                    .background {
                        if row == anchor {
                            Color.surfaceSelected

                            GeometryReader { geo in
                                Color.clear.preference(key: AnchorFrameKey.self, value: geo.frame(in: .global))
                            }
                        }
                    }
                }
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .bottomBar) {
                Button {
                } label: {
                    Image(systemName: "square.and.arrow.up")
                }

                Button {
                } label: {
                    Image(systemName: "doc.on.doc")
                }

                Spacer()
            }
        }
    }
}
