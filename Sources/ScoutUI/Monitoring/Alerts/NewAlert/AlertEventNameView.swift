//
// Copyright 2026 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import SwiftUI

struct AlertEventNameView: View {
    let onSave: (String) -> Void

    @State private var name: String
    @Environment(\.dismiss) private var dismiss
    @FocusState private var isFocused: Bool

    init(name: String, onSave: @escaping (String) -> Void) {
        self._name = State(initialValue: name)
        self.onSave = onSave
    }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: .space12) {
                TextField(text: $name, prompt: Text(verbatim: "Event name")) {
                    Text(verbatim: "Event name")
                }
                .textFieldStyle(.roundedBorder)
                .autocorrectionDisabled()
                .focused($isFocused)

                Spacer()
            }
            .padding(.space16)
            .navigationTitle(en: "Event")
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Text(verbatim: "Cancel")
                    }
                }

                ToolbarItem(placement: .confirmationAction) {
                    Button {
                        onSave(name)
                        dismiss()
                    } label: {
                        Text(verbatim: "Done")
                    }
                    .disabled(name.isEmpty)
                }
            }
        }
        .onAppear {
            isFocused = true
        }
    }
}
