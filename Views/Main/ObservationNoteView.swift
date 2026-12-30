import SwiftUI

/// Optional reflection on the qualitative model. Stored locally with the experiment.
struct ObservationNoteView: View {
    @Binding var note: String
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("観察したことを言葉にしよう").font(.title2.bold())
                    Text("温度の設定を変える前と後で、粒子の動きや表示された平均速度はどう違いましたか？")
                    Text("考察：どの条件を変え、何を同じにしたかも書きましょう。画面上の動きだけで、実際の物質の相や分子速度を判断することはできません。")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    TextEditor(text: $draft)
                        .frame(minHeight: 160)
                        .padding(8)
                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12))
                        .accessibilityLabel("観察メモ")
                        .onChange(of: draft) { _, newValue in
                            if newValue.count > ExperimentRecord.noteLimit {
                                draft = String(newValue.prefix(ExperimentRecord.noteLimit))
                            }
                        }
                    Text("\(draft.count) / \(ExperimentRecord.noteLimit)文字")
                        .font(.caption)
                    Text("任意入力。実験終了時に端末内の記録へ保存されます。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("観察メモ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("キャンセル") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("反映") {
                        note = ExperimentRecord.normalizedNote(draft) ?? ""
                        dismiss()
                    }
                }
            }
            .onAppear { draft = note }
        }
    }
}
