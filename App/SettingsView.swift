import SwiftUI

/// 設定。切り替えは端末に残り、データを消しても変わらない。
struct SettingsView: View {
    @Bindable var session: GameSession

    @State private var isAskingFirst = false
    @State private var isAskingAgain = false
    @State private var hasFailed = false

    var body: some View {
        @Bindable var preferences = session.preferences
        Form {
            Section {
                Toggle("振動", isOn: $preferences.isHapticsOn)
                Toggle("音", isOn: $preferences.isSoundOn)
                Toggle(
                    "揺れと光を弱める",
                    isOn: Binding {
                        preferences.reducesMotion
                    } set: { isOn in
                        session.setReducesMotion(isOn)
                    },
                )
            }
            Section {
                Button("データを消す", role: .destructive) {
                    isAskingFirst = true
                }
            } footer: {
                Text("消した未読、空き容量、強化、特典がすべて無くなり、10 億通から始め直します。")
            }
        }
        .navigationTitle("設定")
        .navigationBarTitleDisplayMode(.inline)
        .alert("データを消しますか？", isPresented: $isAskingFirst) {
            Button("やめる", role: .cancel) {}
            Button("消す", role: .destructive) {
                isAskingAgain = true
            }
        } message: {
            Text("今の一局が無くなります。")
        }
        .alert("本当に消しますか？", isPresented: $isAskingAgain) {
            Button("やめる", role: .cancel) {}
            Button("完全に消す", role: .destructive) {
                hasFailed = !session.eraseEverything()
            }
        } message: {
            Text("元に戻せません。")
        }
        .alert("消せませんでした", isPresented: $hasFailed) {
            Button("閉じる", role: .cancel) {}
        } message: {
            Text("今の一局はそのまま残っています。")
        }
    }
}
