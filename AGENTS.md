# iPhone のゲームの開発

Swift・SpriteKit・SwiftUI で作る iPhone のゲーム。**最初に [docs/README.md](docs/README.md) を読む。** 何のゲームか、守る約束、今の状態は、そこにある。

Claude Code と Codex のどちらでも開発する。この文書が両方の指示書で、`CLAUDE.md` はこれを取り込むだけ。

## どこに何を書くか

この文書とスキルは、次の iOS ゲームの新しいリポジトリにそのままコピーして使う。そのゲームにしか当てはまらないことを、ここに混ぜない。

| 書くこと | 置き場所 |
| --- | --- |
| どのゲームでも使える知識（遊びの考え方、Swift と SpriteKit の書き方、確かめ方） | スキル（`.agents/skills/`） |
| どのゲームでも、毎回の作業で要る決まり | この文書 |
| そのゲーム固有のこと（名前、題材、数字、見た目、固有の型、今の状態、決まったこと） | `docs/` |

- スキルは単独で成り立たせる。`docs/` を参照せず、例もそのゲームの物ではなく、一般的なゲームの物にする。
- 固有の文書への案内は `docs/README.md` に集め、この文書には個別の文書名を書かない。
- 迷ったら、まったく違うゲームのリポジトリに置いても正しい文かどうかで決める。

## 開発の考え方

- 仕様の数字は、遊んで直す出発値。値は GameCore の `Tuning` に一か所で持ち、変えたら同じ変更で仕様も直す。
- ルールの実装と不具合の修正は TDD で進める（[tdd](.agents/skills/tdd/SKILL.md)）。面白さと手触りは本人が実機で遊んで判断する。
- 頼まれたことだけをする。範囲の外で見つけた問題は、直さずに報告する。
- 仕様に無い物を足さない。コードと仕様が食い違ったら、仕様を正とする。
- 作業ごとにモデルを使い分けない。そのための決まりや `.claude/agents/` の定義を、リポジトリに置かない。
- 実装と確認は Mac の CLI で行う。Simulator と実機は iOS でしか分からない点にだけ使う。検査のために画面を描き直さず、アプリと同じルール・シーンを Mac で動かす。

## コマンド

道具は `mise.toml` で版を固定している。最初に `just install`（道具の導入、git hook の有効化、Xcode プロジェクトの生成）。

| コマンド | すること |
| --- | --- |
| `just test` | パッケージの全テスト（Mac） |
| `just test-fast <名前>` | 名前が合うテストだけ |
| `just scenarios` | 操作列を再生する描画検査。画像は `build/preview/` |
| `just scenario <名前>` | そのうち 1 本だけ。名前は `just scenario-names` が出す |
| `just preview` | 最初の画面を 1 枚描く |
| `just lint` / `just fmt` | SwiftFormat・SwiftLint・shellcheck・actionlint の検査 / 整形 |
| `just build` | Xcode プロジェクトを作り直し、iOS Simulator 向けにビルド |
| `just check-docs` | 文書のリンクと見出し、スキルの登録と独立の点検 |
| `just check` | check-docs、lint、test、scenarios、build を順に。コミット前はこれ。CI は check-docs 以外を走らせる |
| `just github-setup` | GitHub の設定・ラベル・main の保護を `.github/` のファイルに合わせる。GitHub に書き込むので、頼まれたときだけ |

`*.xcodeproj` は git 管理外で、`project.yml` から作る。直すのは `project.yml`。

ビルドとテストは `just` から走らせる。`just` は `scripts/heavy.sh` を通し、この Mac 全体で一度に 1 つだけ動かす。`waiting` と出たら、ほかのビルドが終わるのを待っているので、止めずに待つ。`swift` や `xcodebuild` を直接打つときも、前に `scripts/heavy.sh` を付ける。

## 変更ごとの確認

| 変えた物 | 最初に使う確認 | 確かめること |
| --- | --- | --- |
| ルール、確率、セーブ、調整値 | `just test` | 正常系、連打、終わったあとの入力、復元、境界の値 |
| 配置、色、素材 | `just scenarios` の画像 | 小さい端末と大きい端末で、見切れ・重なり・読みやすさ |
| 動き、演出、指の操作 | `just scenarios` に操作列を足す | 開始・途中・終了のフレームで、状態・ノード・画素が合うこと |
| 進む速さ、値段、経済 | GameSimulation の自動プレイヤー | 買えない時間、選ばれない強化、余る通貨 |
| App、SwiftUI、iOS 専用の API | `just build`、必要なら Simulator | セーフエリア、SwiftUI との重なり、中断と復帰 |
| 触り心地、負荷、振動 | 実機（本人） | 反応の遅れ、押しやすさ、フレーム落ち、発熱 |
| 文書、この文書、スキル | `just check-docs` | リンク、見出し、スキルの登録 |

Mac のビルドとテストが通っても、iOS のビルドは別に確かめる（`SKColor` のように型が違う API がある）。操作列の再生はタッチの検査を兼ねず、Mac の画像には SwiftUI の重ね表示が入らない。仮想時刻での描画から iPhone の FPS は推定しない。
報告では、使った環境、見た画像とテスト結果、実機で未確認の点を分ける。

## Architecture

```
App/                          # 組み立てだけ。保存先・乱数の種・振動を選んで渡す。ロジックなし
Packages/GameModules/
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
- **演出はルールを待たせない**: 状態はイベントを返す前に更新が済んでいる。演出を全部飛ばしても、状態も、最後に落ち着く画面も同じになる。
- **遊んでいる間ずっと見える数字は SpriteKit に置く**（Mac の検査画像に写る）。お店や設定など、遊びを止めて開く画面は SwiftUI で App に置く。
- 端末に依存する物（振動、音、共有）は、GameCore が決めた合図（`FeedbackCue` など）を App が受けて鳴らす。保存は `SaveStoring` の後ろに置く。

### 外から見える約束

| 約束 | 依存している物 | 変えるとき |
| --- | --- | --- |
| セーブデータの形（`SaveCodec`） | 遊ぶ人の端末に残った一局 | 版を上げ、前の版を読む分岐を足す。`SaveFixture` の文字列は書き換えない |
| セーブに入る enum の名前 | 同上 | case の名前を変えない。足すのはよい |
| バンドル ID（`project.yml`） | 端末のデータ、App Store Connect | 一度配ったら変えない |
| `Tuning` の名前 | 仕様 | 仕様と一緒に変える |

## 作業に合わせて読むスキル

| 作業 | スキル |
| --- | --- |
| 遊びの中心、強化と値段、初見の流れ、ルール案の検討 | [designing-gameplay](.agents/skills/designing-gameplay/SKILL.md) |
| 操作や達成の演出、ごほうびの大きさ、振動の強弱 | [designing-game-feedback](.agents/skills/designing-game-feedback/SKILL.md) |
| 遊んだ感想から、手触り・速さ・値段を調整 | [tuning-gameplay](.agents/skills/tuning-gameplay/SKILL.md) |
| ルール、状態、操作、セーブ、調整値の実装 | [implementing-gameplay](.agents/skills/implementing-gameplay/SKILL.md) |
| シーン、ノード、配置、指の入力、見た目の実装 | [implementing-rendering](.agents/skills/implementing-rendering/SKILL.md) |
| お店・設定・結果など、SwiftUI の画面 | [building-app-screens](.agents/skills/building-app-screens/SKILL.md) |
| セーブの中身と形、設定の保存、読めないとき | [saving-progress](.agents/skills/saving-progress/SKILL.md) |
| 振動、音、共有、通知、課金など端末の機能、許可 | [integrating-system-apis](.agents/skills/integrating-system-apis/SKILL.md) |
| 失敗の表し方、伝え方、ログ | [designing-errors](.agents/skills/designing-errors/SKILL.md) |
| Swift のファイルを書く、見直す | [writing-swift](.agents/skills/writing-swift/SKILL.md) |
| ルールの追加と不具合の修正を、テストから始める | [tdd](.agents/skills/tdd/SKILL.md) |
| テストの置き場所、期待する値、境目、自動プレイヤー、テストの見直し | [writing-tests](.agents/skills/writing-tests/SKILL.md) |
| 画像と操作列での描画検査 | [verifying-rendering](.agents/skills/verifying-rendering/SKILL.md) |
| カクつき、発熱、メモリ、起動の遅さ | [profiling-performance](.agents/skills/profiling-performance/SKILL.md) |
| iOS のビルド、Simulator、実機への受け渡し | [checking-ios-builds](.agents/skills/checking-ios-builds/SKILL.md) |
| issue を書く、設計を issue に分ける、開いている issue を整える | [writing-issues](.agents/skills/writing-issues/SKILL.md) |
| lint・hook・CI・道具の版を変える。検査が邪魔に見えたとき | [changing-gates](.agents/skills/changing-gates/SKILL.md) |
| `project.yml`、パッケージ、ライブラリや素材の採用、Xcode の版、bot が出した版上げの PR | [configuring-the-project](.agents/skills/configuring-the-project/SKILL.md) |
| `scripts/`、hook、`justfile` のスクリプトを書く | [writing-repo-scripts](.agents/skills/writing-repo-scripts/SKILL.md) |
| このリポジトリから次のゲームを始める | [starting-a-game](.agents/skills/starting-a-game/SKILL.md) |
| スキルを足す、直す、ほかのリポジトリから取り込む | [authoring-skills](.agents/skills/authoring-skills/SKILL.md) |

スキルは `.agents/skills/` で管理する（Codex はここを読む）。Claude Code 用の `.claude/skills/` には同名の symlink だけを置き、スキルを増減したら、上の表と合わせて直す。各スキルには、試し方を書いた `evals/evals.json` を付ける。スキルの本文は英語、この文書と `docs/` は日本語。`.claude/rules/` は使わない。

## 文書を直すとき

- 本人が読む文書なので、短く平易に書く。今の姿だけを書き、変更の経緯は git に任せる。
- 提案（【案】の印）を決定に変えるのは、本人の言葉があったときだけ。範囲がはっきりしなければ、印を残して聞く。
- 数字や名前を変えたら、古い値でリポジトリ全体を検索し、仕様、`Tuning`、そこから計算した見積もりを同じ変更で直す。計算し直せない見積もりには、変更前の値だと書く。`just check-docs` は数字の食い違いを見つけられない。
- 変更のたびに、読む人から見えることが変わったかを考え、変わったなら同じ変更で直す。直す所が無いのも正しい結論。
- 動かして確かめていないコマンドや、まだ無い検査を、あるように書かない。
- 未決定の点が決まったら、答えを仕様に書いてから、未決定の一覧から消す。残りの番号は変えない。

## commit と PR

- 1 つの commit に 1 つの目的。題は英語の命令形で、何が変わるかを書く。
- 一緒に変わる物は同じ commit に入れる。ルールとテスト、`Tuning` と仕様、セーブの形と版と `SaveFixture`、スキルと symlink と表の行。
- 本人が書きかけの変更を混ぜない。頼まれた作業のファイルだけを、名前で選んで入れる。
- hook に止められたら、commit はできていない。原因を直して、もう一度ふつうに commit する。
- 公開される前提で書く。秘密のほか、個人の情報や、使用条件で配れない素材を、commit にも issue にも入れない。
- PR には、なぜ変えるか、確かめたこと、確かめていないことを書く。見た目の変更には `just scenarios` の画像を付ける。
- PR を出す前に、差分を他人の目で読み直す。`Closes #N` は、issue の条件をすべて満たしたときだけ書く。
- CI の結果は、最後の commit のものだけを数える。待ちや未実行は合格ではない。同じ失敗を 3 回直せなければ、止めて報告する。
- これから作る物は GitHub の issue に置く。頼まれずに着手しない。「次の issue」と言われたら、`Depends on #N` がすべて閉じている中で番号が一番小さいものを選ぶ。ラベルが `needs decision` か `on hold` のものは飛ばす。`playtest` のものは、終えたら本人に遊んでもらう。
- ラベルの一覧と意味は `.github/labels.json` にある。

## 動作確認の分担

- エージェントは Mac でテスト・描画検査・iOS ビルドまで行う。Simulator での操作は、iOS でしか分からない変更のときだけ。起動するのは Mac 全体で 1 台までにし、自分で起動したものは終わったら閉じる。普段は本人に iPhone の接続や操作を頼まない。
- 本人は同じ Mac で別の作業をしている。Xcode はコマンドでビルドし、画面を奪わない。本人に見せるためにアプリを前面に出すときだけ `open -b <ID>` を単独で実行する（Xcode は `com.apple.dt.Xcode`）。
- 手触り・速さ・面白さの判断は本人が実機でする。エージェントは、本人に見てほしい場面を絞って伝える。

## 確認が要ること

- 素材の購入、外部への送信、署名や配布、依存ライブラリの追加、バンドル ID や対応端末の変更は、先に本人に確かめる。
- lint・hook・CI の検査を緩める変更は、理由を添えて本人に確かめる。hook を飛ばさない。
- push、PR、マージなど GitHub への書き込みは、その会話で頼まれた範囲だけ行う。issue を進めるよう頼まれたら、そのブランチの push と PR までを含み、マージは含まない。
- 秘密らしいファイル（`.env`、署名の鍵、`*.p12`）は読まない。作らない。
