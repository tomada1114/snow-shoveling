import GameCore
import SwiftUI

/// 「機能」の画面。並ぶ物も値段も買えるかも、GameCore の一覧をそのまま出す。
struct ShopView: View {
    let session: GameSession

    private var offers: [ShopOffer] {
        session.store.state.shopOffers(tuning: session.store.tuning)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent("空き容量") {
                        Text(CountFormat.storage(kilobytes: session.store.state.freeSpaceKB))
                            .font(.headline)
                            .monospacedDigit()
                            .foregroundStyle(.primary)
                    }
                }
                Section("強化") {
                    rows { item in
                        if case .upgrade = item {
                            return true
                        }
                        return false
                    }
                }
                Section("配信停止") {
                    rows { item in
                        if case .unsubscribe = item {
                            return true
                        }
                        return false
                    }
                }
                Section {
                    NavigationLink("設定") {
                        SettingsView(session: session)
                    }
                }
            }
            .navigationTitle("機能")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("閉じる") {
                        session.panel = nil
                    }
                }
            }
        }
    }

    private func rows(where belongs: (ShopItem) -> Bool) -> some View {
        ForEach(offers.filter { belongs($0.item) }) { offer in
            ShopRow(offer: offer, tuning: session.store.tuning) {
                session.buy(offer.item)
            }
        }
    }
}

/// 買う物 1 つ。
private struct ShopRow: View {
    let offer: ShopOffer
    let tuning: Tuning
    let buy: () -> Void

    private var isStoppedSender: Bool {
        if case .unsubscribe = offer.item {
            return offer.status == .soldOut
        }
        return false
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(offer.displayName(tuning: tuning))
                        .font(.headline)
                        .strikethrough(isStoppedSender)
                    if offer.maxLevel > 1 {
                        Text("\(offer.level)/\(offer.maxLevel)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .accessibilityLabel("\(offer.maxLevel) 段のうち \(offer.level) 段")
                    }
                }
                Text(offer.displayEffect(tuning: tuning))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
            action
        }
        .padding(.vertical, 4)
        // 「済み」の Label があると、区切り線がその文字の左端から始まってしまう。
        .alignmentGuide(.listRowSeparatorLeading) { $0[.leading] }
    }

    @ViewBuilder private var action: some View {
        switch offer.status {
        case let .onSale(priceKB, isAffordable):
            Button(action: buy) {
                Text(CountFormat.storage(kilobytes: priceKB))
                    .font(.subheadline.bold().monospacedDigit())
                    .frame(minWidth: 72, minHeight: 44)
            }
            .buttonStyle(.borderedProminent)
            .disabled(!isAffordable)
        case .laterInbox:
            Text("先の受信箱で")
                .font(.caption)
                .foregroundStyle(.secondary)
        case .soldOut:
            Label("済み", systemImage: "checkmark")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}
