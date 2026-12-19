# 春まで雪かき

雪に埋もれた町を、指ですくって投げて掘り出し、春にする iPhone のゲーム。縦画面、親指 1 本、2〜3 時間で終わる一続きのクリア型。Swift・SpriteKit・SwiftUI で作り、App Store に出す。
失敗も時間切れもなく、触った分だけ必ず進む。残りの重さが増えることはない。仕様は [ゲームの設計](docs/product/game-design.md)、未決定の点は [遊んで確かめる点](docs/product/open-questions.md)。

題材を雪かきに変えて、作り直している途中。コードに前の題材が残っていても、仕様は設計を正とする。

Claude Code と Codex のどちらでも開発する。この文書が両方の指示書で、`CLAUDE.md` はこれを取り込むだけ。

## 開発の考え方

- 仕様の数字はすべて調整前の出発値。値は GameCore の `Tuning` に一か所で持ち、変えたら同じ変更で仕様の表も直す。
- ルールの実装と不具合の修正は TDD で進める。小さなテストが意図した理由で失敗するのを確かめ、最小の実装で通してから整える。面白さと手触りは本人が実機で遊んで判断する。
- 実装と確認は Mac の CLI で行う。Simulator と実機は iOS でしか分からない点にだけ使う。検査のために画面を描き直さず、アプリと同じルール・シーンを Mac で動かす。
- 仕様に無い物を足さない。入れないと決めた物（降り足す雪、放置での進行、周回、失敗や時間制限、広告と課金、3 種類目の雪、買える物の印）は、設計の「入れないと決めたもの」にある。
- 次の作品との共通化は、同じ必要が生じてから考える。

## コマンド

道具は `mise.toml` で版を固定している。最初に `just install`（道具の導入、git hook の有効化、Xcode プロジェクトの生成）。

| コマンド | すること |
| --- | --- |
| `just test` | パッケージの全テスト（Mac、数秒） |
| `just test-fast <名前>` | 名前が合うテストだけ |
| `just scenarios` | 操作列を再生する描画検査。画像は `build/preview/` |
| `just preview` | 最初の画面を 1 枚描く |
| `just lint` / `just fmt` | SwiftFormat・SwiftLint・shellcheck・actionlint の検査 / 整形 |
| `just build` | Xcode プロジェクトを作り直し、iOS Simulator 向けにビルド |
| `just check` | lint、test、scenarios、build を順に。コミット前と CI はこれ |

`HaruMadeYukikaki.xcodeproj` は git 管理外で、`project.yml` から作る。直すのは `project.yml`。

## 変更ごとの確認

| 変えた物 | 最初に使う確認 | 確かめること |
| --- | --- | --- |
| ルール、確率、セーブ、調整値 | `just test` | 正常系、連打、終わったあとの入力、復元、境界の値 |
| 配置、色、素材 | `just scenarios` の画像 | 小さい端末と大きい端末で、見切れ・重なり・読みやすさ |
| 動き、演出、指の操作 | `just scenarios` に操作列を足す | 開始・途中・終了のフレームで、状態・ノード・画素が合うこと |
| 進む速さ、値段、経済 | GameSimulation の自動プレイヤー | 買えない時間、帯から外れた強化、余る通貨 |
| App、SwiftUI、iOS 専用の API | `just build`、必要なら Simulator | セーフエリア、SwiftUI との重なり、中断と復帰 |
| 触り心地、負荷、振動 | 実機（本人） | 反応の遅れ、押しやすさ、フレーム落ち、発熱 |

Mac のビルドとテストが通っても、iOS のビルドは別に確かめる（`SKColor` のように型が違う API がある）。操作列の再生はタッチの検査を兼ねず、Mac の画像には SwiftUI の重ね表示が入らない。仮想時刻での描画から iPhone の FPS は推定しない。
報告では、使った環境、見た画像とテスト結果、実機で未確認の点を分ける。文書とスキルだけの変更は、リンク、参照先、呼び出し条件、差分を確かめる。

## Architecture

```
App/                          # 組み立てだけ。保存先・乱数の種・振動を選んで渡す。ロジックなし
Packages/YukikakiKit/
├── Sources/GameCore/         # ルール。UI・描画・端末の framework を import しない
│   ├── Tuning/               #   調整値のすべて
│   ├── Rules/                #   状態、操作、イベント、乱数、指の判定
│   ├── Formatting/           #   画面に出す数字の書式
│   ├── Save/                 #   セーブの版つき変換と置き場所
│   └── GameStore.swift       #   遊んでいる一局の持ち主（シーンと SwiftUI が共有）
├── Sources/GameRendering/    # iOS と macOS で共有する SpriteKit のシーン。SwiftUI を import しない
├── Sources/GameSimulation/   # 自動プレイヤー。バランスの検査用で、製品に入れない
├── Sources/GamePreview/      # シーンを Mac で描き、操作列を再生して検査する CLI
└── Tests/                    # Swift Testing。対象と同じフォルダ分け
```

- 依存は一方向: GameCore ← GameRendering ← App、GameCore ← GameSimulation。GameCore は何にも依存しない。`.swiftlint.yml` の独自規則と `ArchitectureBoundaryTests` が二重に守り、禁止する framework の一覧は一緒に変える。
- 流れは一本: 指 → `GameScene.pointerDown/Moved/Up` → `Command` → `GameStore.send` → `GameState.apply` → `[GameEvent]` → 演出。時間は `GameScene.update` → `GameStore.advance(by:)`。状態を変える入口はこの 2 つだけ。
- **決定論**: ルールは時計も端末の乱数も読まない。乱数は種つきで状態の一部、時間は渡された分だけ進む。同じ種と同じ操作列からは必ず同じ結果になり、テスト・自動プレイヤー・描画検査が同じ一局を再生できる。種を端末の乱数から取るのは `App/` の 1 か所。
- **町の雪を並べない**: 状態が持つのは、町の残りの重さと、開いた場所のマス目だけ。マス目の数は、地区が進んで重さの桁が変わっても同じ。描画はノードを使い回す。
- **演出はルールを待たせない**: 状態はイベントを返す前に更新が済んでいる。演出を全部飛ばしても、状態も、最後に落ち着く画面も同じになる。
- **遊んでいる間ずっと見える数字は SpriteKit に置く**（Mac の検査画像に写る）。お店・地図・設定・結果の画面は SwiftUI で App に置く。
- 端末に依存する物（振動、音、共有）は、GameCore が決めた合図（`FeedbackCue` など）を App が受けて鳴らす。保存は `SaveStoring` の後ろに置く。
- 理由と書き方の詳細は、ルールが [implementing-gameplay](.agents/skills/implementing-gameplay/SKILL.md)、描画が [implementing-rendering](.agents/skills/implementing-rendering/SKILL.md)。設計を変えるときは、そのスキルの文を同じ変更で書き直す。設計の説明書や決定の記録は別に作らない。

### 外から見える約束

| 約束 | 依存している物 | 変えるとき |
| --- | --- | --- |
| セーブデータの形（`SaveCodec`、版 2） | 遊ぶ人の端末に残った一局 | 版を上げ、前の版を読む分岐を足す。`SaveFixture` の文字列は書き換えない |
| セーブに入る enum の名前（道具、場所など） | 同上 | case の名前を変えない。足すのはよい |
| バンドル ID（`project.yml`） | 端末のデータ、App Store Connect | 一度配ったら変えない |
| `Tuning` の名前 | 仕様の表、スキル | 仕様の表と一緒に変える |

## 作業に合わせて読むもの

| 作業 | スキル | 資料 |
| --- | --- | --- |
| 遊びの中心、強化と値段、初見の流れ、ルール案の検討 | [designing-gameplay](.agents/skills/designing-gameplay/SKILL.md) | [ゲームの設計](docs/product/game-design.md) |
| すくう・投げる・場所が片付く演出と、振動の強弱 | [designing-game-feedback](.agents/skills/designing-game-feedback/SKILL.md) | 同上（手触りの出発値） |
| ルール、状態、操作、セーブ、調整値の実装 | [implementing-gameplay](.agents/skills/implementing-gameplay/SKILL.md) | 同上 |
| シーン、ノード、配置、指の入力、見た目の実装 | [implementing-rendering](.agents/skills/implementing-rendering/SKILL.md) | 同上（画面） |
| TDD、不具合の再現、テストの置き場所、自動プレイヤー | [testing-gameplay](.agents/skills/testing-gameplay/SKILL.md) | [開発と動作確認](docs/development.md) |
| 画像と操作列での描画検査 | [verifying-rendering](.agents/skills/verifying-rendering/SKILL.md) | 同上 |
| 遊んだ感想から、手触り・速さ・値段を調整 | [tuning-gameplay](.agents/skills/tuning-gameplay/SKILL.md) | [遊んで確かめる点](docs/product/open-questions.md) |
| iOS のビルド、Simulator、実機への受け渡し | [checking-ios-builds](.agents/skills/checking-ios-builds/SKILL.md) | [開発と動作確認](docs/development.md) |

スキルは `.agents/skills/` で管理する（Codex はここを読む）。Claude Code 用の `.claude/skills/` には同名の symlink だけを置き、スキルを増減したら合わせて直す。スキルの本文は英語、この文書と `docs/` は日本語。

## 動作確認の分担

- エージェントは Mac でテスト・描画検査・iOS ビルドまで行う。Simulator での操作は、iOS でしか分からない変更のときだけ。普段は本人に iPhone の接続や操作を頼まない。
- 本人は同じ Mac で別の作業をしている。Xcode はコマンドでビルドし、画面を奪わない。本人に見せるためにアプリを前面に出すときだけ `open -b <ID>` を単独で実行する（Xcode は `com.apple.dt.Xcode`）。
- 手触り・速さ・面白さの判断は本人が実機でする。エージェントは、本人に見てほしい場面を絞って伝える。

## 確認が要ること

- 素材の購入、外部への送信、署名や配布、依存ライブラリの追加、バンドル ID や対応端末の変更は、先に本人に確かめる。
- lint・hook・CI の検査を緩める変更は、理由を添えて本人に確かめる。hook を飛ばさない。
- push、PR、マージなど GitHub への書き込みは、その会話で頼まれた範囲だけ行う。
- 秘密らしいファイル（`.env`、署名の鍵、`*.p12`）は読まない。作らない。
