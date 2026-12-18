# 未読ゼロ（Unread Zero）

未読が 10 億件たまったスマホを、指で消して 0 件にする iPhone のゲーム。Swift・SpriteKit・SwiftUI で作っている。

## いま動く範囲

基盤と、最初の操作「払う」を端から端まで通した手本まで。行を横に払うと消え、残りの数字が減り、空き容量が貯まり、下の行が詰まる。受信箱が空になると次に進む。強化、道具、買い物の画面、音はこれから。

確認は Mac でのテスト・描画検査と、iOS Simulator 向けのビルドまで。実機ではまだ動かしていない。

## 始め方

Xcode 27 と [mise](https://mise.jdx.dev/) が要る。

```sh
just install   # 道具の導入、git hook の有効化、Xcode プロジェクトの生成
just check     # lint、テスト、描画検査、iOS ビルド
```

## 読む場所

| 知りたいこと | 読む場所 |
| --- | --- |
| 何を作るか（ルール、強化、値段、終わり方、入れない物） | [ゲームの設計](docs/product/game-design.md) |
| まだ決まっていない点、遊んで確かめる点 | [遊んで確かめる点](docs/product/open-questions.md) |
| 構成、コマンド、変更ごとの確認、エージェントとの約束 | [AGENTS.md](AGENTS.md) |
| Mac での検査のしくみ、Simulator と実機の使いどころ | [開発と動作確認](docs/development.md) |
