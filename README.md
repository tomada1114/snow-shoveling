# 春まで雪かき

[![CI](https://github.com/tomada1114/snow-shoveling/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/tomada1114/snow-shoveling/actions/workflows/ci.yml)

雪に埋もれた町を、指ですくって投げて掘り出し、春にする iPhone のゲーム。Swift・SpriteKit・SwiftUI で作っている。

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
| どんなゲームか。設計、未決定の点、作りの案内 | [docs/README.md](docs/README.md) |
| コマンド、構成、変更ごとの確認、エージェントとの約束 | [AGENTS.md](AGENTS.md) |
| これから作る物 | [GitHub の issue](https://github.com/tomada1114/snow-shoveling/issues) |
