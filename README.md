# 春まで雪かき

雪に埋もれた町を、指ですくって投げて掘り出し、春にする iPhone のゲーム。Swift・SpriteKit・SwiftUI で作っている。リポジトリの名前は、前の題材（未読メール）のときの `unread-zero` のまま。

## いま動く範囲

題材を雪かきに変えて、作り直している途中。プロジェクトの名前と設計は新しいが、動く中身はまだ前の題材のまま。作り直しで最初に目指すのは、地区 1「わが家」を 10 分遊べるところ。

## 始め方

Xcode 27 と [mise](https://mise.jdx.dev/) が要る。

```sh
just install   # 道具の導入、git hook の有効化、Xcode プロジェクトの生成
just check     # lint、テスト、描画検査、iOS ビルド
```

## 読む場所

| 知りたいこと | 読む場所 |
| --- | --- |
| 何を作るか（ルール、道具と強化、値段、終わり方、入れない物） | [ゲームの設計](docs/product/game-design.md) |
| まだ決まっていない点、遊んで確かめる点 | [遊んで確かめる点](docs/product/open-questions.md) |
| 構成、コマンド、変更ごとの確認、エージェントとの約束 | [AGENTS.md](AGENTS.md) |
| Mac での検査のしくみ、Simulator と実機の使いどころ | [開発と動作確認](docs/development.md) |
