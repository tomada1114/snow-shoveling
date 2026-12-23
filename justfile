# 開発の作業をまとめた入口（https://just.systems）。
# ツールは mise から呼ぶ（版は mise.toml で固定）。just がなくても、各レシピの中身を
# そのまま打てば同じことができる。

# パッケージの場所。test・preview・scenarios はここで走らせる。
kit := "Packages/GameModules"

# レシピの一覧を出す
default:
    @just --list

# 版を固定したツールを入れ、git hook を有効にし、Xcode プロジェクトを作る
install:
    mise install
    git config core.hooksPath .githooks
    just generate

# project.yml から HaruMadeYukikaki.xcodeproj を作り直す
generate:
    mise exec -- xcodegen generate

# Swift ファイルを整形する（書き換える）
fmt:
    mise exec -- swiftformat .

# 確認だけの lint（swiftformat --lint、swiftlint、shellcheck、actionlint）。pre-commit と CI も同じものを走らせる
lint:
    mise exec -- scripts/lint.sh

# パッケージのテストを Mac 上で走らせる
test:
    cd {{kit}} && swift test

# FILTER に当たるテストだけを走らせる（swift test --filter）
test-fast FILTER:
    cd {{kit}} && swift test --filter '{{FILTER}}'

# 代表の 1 枚を PNG に描く（OUT はリポジトリのルートからの相対パスでもよい）
preview OUT="build/preview/still.png":
    mkdir -p "$(dirname '{{absolute_path(OUT)}}')"
    cd {{kit}} && swift run GamePreview still '{{absolute_path(OUT)}}'

# 決めてある場面をすべて PNG に描き、OUT のディレクトリに書き出す
scenarios OUT="build/preview":
    mkdir -p '{{absolute_path(OUT)}}'
    cd {{kit}} && swift run GamePreview scenarios '{{absolute_path(OUT)}}'

# アプリを iOS Simulator 向けにビルドする（署名なし。特定の端末は要らない）
build: generate
    xcodebuild build -project HaruMadeYukikaki.xcodeproj -scheme HaruMadeYukikaki -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO

# 文書のリンクと見出し、スキルの登録を点検し、点検スクリプト自身のテストも走らせる
check-docs:
    python3 scripts/check_docs.py
    python3 -m unittest discover -s scripts/tests

# 変更を出す前の確認: check-docs、lint、test、scenarios、build を順に
check: check-docs lint test scenarios build

# GitHub の設定・ラベル・main の保護を .github/ のファイルに合わせる（GitHub に書き込む。管理者が手で走らせる）
github-setup:
    python3 scripts/setup_github.py

# ビルドの生成物と、生成した Xcode プロジェクトを消す
clean:
    rm -rf .build {{kit}}/.build build DerivedData HaruMadeYukikaki.xcodeproj
