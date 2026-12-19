import GameCore
import GameRendering
import SpriteKit
import SwiftUI

/// 一覧と、その上に重なる買い物・特典の画面。
struct GameView: View {
    @Bindable var session: GameSession

    var body: some View {
        GeometryReader { geometry in
            SpriteView(scene: session.scene)
                .ignoresSafeArea()
                .onChange(of: geometry.safeAreaInsets, initial: true) { _, insets in
                    session.scene.safeArea = SafeArea(top: insets.top, bottom: insets.bottom)
                }
        }
        .overlay {
            if case let .perks(granted) = session.panel {
                PerkPanel(session: session, granted: granted)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: session.panel)
        .sheet(isPresented: $session.isShopOpen) {
            ShopView(session: session)
        }
    }
}

/// 特典の画面。候補があればカードを選び、無ければ、もらった物を見せて閉じる。
struct PerkPanel: View {
    let session: GameSession
    let granted: Perk?

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.opacity(0.45)
                .ignoresSafeArea()
            // 文字を大きくしている端末で入りきらないときだけ、送れるようにする。
            ViewThatFits(in: .vertical) {
                cards
                ScrollView { cards }
            }
            .padding(16)
        }
        .accessibilityAddTraits(.isModal)
    }

    private var cards: some View {
        VStack(spacing: 12) {
            if let granted {
                heading("特典をもらった")
                PerkCard(perk: granted)
                if session.store.state.perkOffer.isEmpty {
                    Button {
                        session.panel = nil
                    } label: {
                        Text("続ける")
                            .font(.headline)
                            .frame(maxWidth: .infinity, minHeight: 56)
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            if !session.store.state.perkOffer.isEmpty {
                heading("特典を 1 つ選ぶ")
                ForEach(session.store.state.perkOffer, id: \.self) { perk in
                    Button {
                        session.choose(perk)
                    } label: {
                        PerkCard(perk: perk)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.title2.bold())
            .foregroundStyle(.white)
            .accessibilityAddTraits(.isHeader)
    }
}

/// 特典 1 枚。名前と、変わること。
private struct PerkCard: View {
    let perk: Perk

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(perk.displayName)
                .font(.headline)
            Text(perk.displayEffect)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .padding(16)
        .background(.background, in: .rect(cornerRadius: 16))
        .contentShape(.rect)
    }
}
