//
// Copyright 2027 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct IncidentAffectedDetailView: View {
    let title: String
    let kind: IncidentKind
    let categories: [IncidentAffected]

    @State private var categoryID: IncidentAffected.ID
    @State private var selectedID: Segment.ID?

    init(title: String, kind: IncidentKind, categories: [IncidentAffected], initialCategory: IncidentAffected.ID) {
        self.title = title
        self.kind = kind
        self.categories = categories
        self._categoryID = State(initialValue: initialCategory)
    }

    var body: some View {
        VStack(spacing: 0) {
            tabs

            if let category = categories.first(where: { $0.id == categoryID }) {
                Section(rowEdges: .top) {
                    Text(verbatim: category.subtitle)
                        .font(.sansRow)
                        .foregroundStyle(Color.textMuted)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, .space4)
                }

                SectionGap()

                if category.segments.isEmpty {
                    Placeholder(text: "No \(category.title.lowercased()) available")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        breakdown(category)
                    }
                    .id(category.id)
                }
            }
        }
        .toolbarBackground(kind.background, for: .navigationBar)
        .toolbarBackground(.visible, for: .navigationBar)
        .monospacedNavigationTitle(en: title, divider: kind.border)
    }

    private var tabs: some View {
        ScrollViewReader { proxy in
            Group {
                if #available(iOS 17, macOS 14, *) {
                    tabScrollView.defaultScrollAnchor(categoryID == categories.last?.id ? .trailing : .leading)
                } else {
                    tabScrollView.onAppear {
                        DispatchQueue.main.async { proxy.scrollTo(categoryID, anchor: .center) }
                    }
                }
            }
            .fadingEdge(width: .spaceGutter)
            .onChange(of: categoryID) { id in
                withAnimation(.easeInOut(duration: 0.2)) { proxy.scrollTo(id, anchor: .center) }
            }
        }
    }

    private var tabScrollView: some View {
        ScrollView(.horizontal) {
            HStack(spacing: .space24) {
                ForEach(categories) { category in
                    Button {
                        categoryID = category.id
                        selectedID = nil
                    } label: {
                        Text(verbatim: category.title)
                            .font(.sansHeadline)
                            .foregroundStyle(category.id == categoryID ? Color.textPrimary : Color.textPeriod)
                            .fixedSize()
                            .frame(height: .rowRegular)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.solid)
                    .accessibilityAddTraits(category.id == categoryID ? .isSelected : [])
                    .id(category.id)
                }
            }
            .padding(.horizontal, .spaceGutter)
        }
        .scrollIndicators(.hidden)
    }

    private func breakdown(_ category: IncidentAffected) -> some View {
        let total = category.total
        let selected = category.segments.first { $0.id == selectedID }

        return LazyVStack(spacing: 0) {
            Section {
                IncidentAffectedArc(segments: category.segments, selectedID: selected?.id)
                    .overlay(alignment: .bottom) {
                        readout(category, selected: selected, total: total)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, .space4)
                    .padding(.bottom, .space12)
            }

            Section(rowEdges: .top) {
                Separator()

                LazyVStack(spacing: 0) {
                    ForEach(category.segments) { segment in
                        row(segment, category: category, total: total)
                        Separator.dashed
                    }
                }

                Text(verbatim: "Tap a row to highlight its segment. Tap it again to see all.")
                    .font(.sansCaption)
                    .foregroundStyle(Color.textMuted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, .space12)
            }
        }
    }

    private func readout(_ category: IncidentAffected, selected: Segment?, total: Int) -> some View {
        VStack(spacing: 0) {
            Text(verbatim: selected.map { category.label(for: $0) } ?? category.title)
                .font(.sansRowStrong)
                .lineLimit(1)

            HStack(alignment: .firstTextBaseline, spacing: .space4) {
                Text(verbatim: "\(selected?.count ?? total)")
                    .font(.roundedNumberXL)

                if let selected {
                    Text(verbatim: "of \(total) · \(IncidentAffected.percentage(for: selected, total: total))")
                        .font(.sansTitle)
                        .foregroundStyle(Color.textMuted)
                }
            }
        }
        .padding(.horizontal, .spaceGutter)
        .accessibilityElement(children: .combine)
    }

    private func row(_ segment: Segment, category: IncidentAffected, total: Int) -> some View {
        let isSelected = segment.id == selectedID

        return Button {
            withAnimation(.easeInOut(duration: 0.3)) {
                selectedID = isSelected ? nil : segment.id
            }
        } label: {
            HStack(spacing: .space12) {
                RoundedRectangle(cornerRadius: 3)
                    .fill(segment.color)
                    .opacity(selectedID == nil || isSelected ? 1 : 0.55)
                    .frame(width: 10, height: 10)
                    .accessibilityHidden(true)

                Text(verbatim: category.label(for: segment, disambiguate: true))
                    .font(isSelected ? .sansRowStrong : .sansRow)
                    .lineLimit(1)

                Spacer(minLength: .space8)

                Text(verbatim: "\(segment.count)")
                    .font(.monoValue)

                Text(verbatim: IncidentAffected.percentage(for: segment, total: total))
                    .font(.monoValue)
                    .foregroundStyle(Color.textMuted)
                    .frame(minWidth: 40, alignment: .trailing)
            }
            .padding(.horizontal, .space8)
            .frame(height: .rowRegular)
            .background(isSelected ? Color.surfaceSelected : .clear, in: RoundedRectangle(cornerRadius: .radiusBlock))
            .contentShape(Rectangle())
            .accessibilityElement(children: .combine)
        }
        .buttonStyle(.solid)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
