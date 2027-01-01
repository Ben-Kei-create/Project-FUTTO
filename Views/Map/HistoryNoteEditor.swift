import SwiftUI

struct HistoryNoteEditor: View {
    @State var note: String
    let save: (String?) -> Bool
    @State private var showError = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("観察メモ") {
                    TextEditor(text: $note)
                        .frame(minHeight: 160)
                        .accessibilityLabel("観察メモ")
                        .accessibilityIdentifier("history.note")
                        .onChange(of: note) { _, value in
                            if value.count > ExperimentRecord.noteLimit {
                                note = String(value.prefix(ExperimentRecord.noteLimit))
                            }
                        }
                    Text("\(note.count) / \(ExperimentRecord.noteLimit)文字")
                        .font(.caption)
                    Text("メモだけを編集します。設定温度・日時・記録ID・進捗は変わりません。空欄にして保存するとメモのみ削除されます。")
                        .font(.caption)
                }
            }
            .navigationTitle("メモの編集")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("キャンセル") { dismiss() }.accessibilityIdentifier("history.note.cancel") }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        if save(ExperimentRecord.normalizedNote(note)) { dismiss() }
                        else { showError = true }
                    }
                    .accessibilityIdentifier("history.note.save")
                }
            }
            .alert("メモを保存できませんでした", isPresented: $showError) {
                Button("閉じる", role: .cancel) {}
            }
        }
    }
}
