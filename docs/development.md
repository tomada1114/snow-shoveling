# 開発と動作確認

実装、実行、画像と数値の確認は Mac の CLI で行う。iOS でしか分からない点にだけ Simulator か実機を使う。コマンドの一覧と、変更ごとに最初に使う確認は [AGENTS.md](../AGENTS.md) にある。ここには、その裏のしくみを書く。

## なぜ Mac で確かめられるか

iOS アプリと Mac の検査が、同じルール（GameCore）、同じシーン（GameRendering）、同じ素材を使う。検査専用に画面を描き直すと、本番だけにある不具合を見逃すので、しない。

| 部分 | 持つ物 | Mac での確かめ方 |
| --- | --- | --- |
| GameCore | UI に依存しないルール。乱数・時間・保存先を外から渡す | `just test` |
| GameRendering | 共有する SpriteKit のシーン、配置、演出、指の入力の受け口 | `just test`（配置の計算）、`just scenarios`（描いた結果） |
| GameSimulation | 決まった手順で遊ぶ自動プレイヤー | `just test` |
| GamePreview | SKRenderer と Metal でシーンを画像にし、操作列を再生する CLI | `just scenarios`、`just preview` |
| App | SwiftUI の画面、保存先、振動、中断と復帰 | `just build`、Simulator、実機 |

## 描画検査（GamePreview）

`Packages/GameModules` で実行する。`just` のレシピは同じ物を呼ぶ。

```sh
swift run GamePreview still <出力先.png> [幅x高さ]    # 最初の画面を 1 枚
swift run GamePreview scenarios <出力先フォルダ>       # 全シナリオ
swift run GamePreview scenario <名前> <出力先フォルダ>  # 1 本だけ
swift run GamePreview list                             # シナリオの名前
```

シナリオは、乱数の種と画面の大きさを固定し、1/60 秒ずつ時刻を進めながら、アプリと同じ `GameScene.pointerDown/Moved/Up` に操作を送る。途中で 3 つを照らし合わせる。

- **状態**: `GameStore.state` の値
- **ノード**: 位置と、飛んでいく途中の物の数
- **画素**: 描いた画像の決まった点の色

画像は `<シナリオ名>-<フレーム番号>-<ラベル>.png` で残る。失敗すると、シナリオ名とフレーム番号を出して非ゼロで終わる。直したら同じシナリオを走らせ直す。シナリオの足し方は [verifying-rendering](../.agents/skills/verifying-rendering/SKILL.md)。

知っておく落とし穴:

- `scaleMode = .resizeFill` は App 側で設定する。SKView の無い GamePreview では、シーンのサイズが 0 になって何も描かれない。
- SKRenderer は背景色を塗らないことがある。描画先のクリア色をシーンの背景色に合わせている。
- 最初のフレームの時刻は 0 にしない。最初の更新が基準の時刻になる。
- CI の macOS ランナーで Metal が使えるかは、ランナーしだい。`MTLCreateSystemDefaultDevice()` が `nil` なら `Metal is not available` で失敗する。

## Mac では分からないこと

- 操作列の再生は、タッチそのもの（指の太さ、端のスワイプとの衝突、通知センター、ホームバー）の検査を兼ねない。
- Mac の画像には、SwiftUI の重ね表示（お店、地図、設定）が入らない。
- 仮想時刻で描いているので、描画の速さから iPhone の FPS は推定できない。
- Mac でビルドできても iOS でビルドできるとは限らない。`just build` で確かめる。

## iOS のビルドと Simulator

```sh
just build     # xcodegen generate のあと、iOS Simulator 向けにビルド（署名なし、Apple シリコン用だけ）
```

`HaruMadeYukikaki.xcodeproj` は git 管理外で、`project.yml` から作る。Simulator で動かす必要があるのは、セーフエリア、SwiftUI との重なり、タップの当たり判定、中断と復帰を変えたとき。手順は [checking-ios-builds](../.agents/skills/checking-ios-builds/SKILL.md)。

## Mac を重くしないために

開発に使う Mac はメモリが 16 GB で、ビルドが重なると全部が遅くなる。エージェントは何本動かしてもよいが、重い作業は一度に 1 つにする。

- **順番待ち**: `just` のテスト、描画検査、ビルドは `scripts/heavy.sh` を通り、ほかの worktree やリポジトリの分も含めて 1 つずつ動く。待つのは最長 30 分。途中で止めてもロックは残らない。
- **ビルドする範囲**: 手元の `just build` は Apple シリコン用だけを作る。CI は Intel 用も作る。
- **出力先**: `just` のビルド出力は、すべて `~/Library/Developer/Xcode/DerivedData` の下に入る。`swift` を直接打つと `Packages/GameModules/.build` に出る。
- **Simulator**: iOS でしか分からない確認のときだけ、1 台起動して、終わったら閉じる。

Simulator のメモリが足りなくなったら、[SimSlim](https://github.com/MobAI-App/simslim)（MIT、使わない常駐サービスを止める）が候補になる。まだ試していない。入れる前に本人に確かめる。

## 実機で本人が見ること

入力から反応までの遅れ、指での押しやすさ、振動の強さと間合い、雪の絵を書き換えながら投げるときの滑らかさと発熱。[遊んで確かめる点](product/open-questions.md)の 1・4・5・8・9・10 は実機でしか分からない。

## 検査と hook

- `scripts/lint.sh` を、`just lint`、git の pre-commit hook、CI が共用する。hook は `just install` で有効になる。
- CI（`.github/workflows/ci.yml`）は、lint、テストと描画検査、iOS ビルドを走らせ、描画検査の画像を成果物として残す。workflow の危ない書き方は zizmor が見る。これは CI だけにあり、`just check` には入らない。
- Mac が要る確認は 1 つの job にまとめ、GitHub の `xcode-27` ランナーで走らせる。GitHub の Mac は空きが足りないことがあり、15 分待っても割り当てられないと、始まる前に `The job was not acquired by Runner` で打ち切られる。こちらの同時実行の上限とは別の話で、`macos-26` でも起きる。
- 打ち切られただけの run は、`.github/workflows/retry-unstarted-jobs.yml` が自動で走らせ直す。最初の回を含めて 5 回まで。検査が 1 つでも落ちた run には触らない。CI が赤くても、このワークフローが動いている間は結果を待つ。5 回とも割り当てられなければ、時間を置いて `gh run rerun <番号> --failed` を実行する。
- SwiftLint は opt-in の規則を全部有効にし、外した規則には `.swiftlint.yml` に理由を書いてある。GameCore が描画や UI の framework を import しないことは、独自規則とテストの両方で守る。
