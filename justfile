# 開発の作業をまとめた入口（https://just.systems）。
# ツールは mise から呼ぶ（版は mise.toml で固定）。just がなくても、各レシピの中身を
# そのまま打てば同じことができる。

# パッケージの場所。test・preview・scenarios はここで走らせる。
kit := "Packages/GameModules"

# ビルドとテストは、この Mac で一度に 1 つだけ走らせる（理由は scripts/heavy.sh）。
heavy := quote(justfile_directory() / "scripts/heavy.sh")

# パッケージのビルド出力。Xcode と同じ DerivedData の下に、作業フォルダごとに分けて置く。
# リポジトリや worktree が増えても、ウイルス対策ソフトから外す場所は DerivedData の 1 か所で済む。
checkout_id := replace_regex(sha256(justfile_directory()), "^(.{12}).*$", "$1")
scratch := home_directory() / "Library/Developer/Xcode/DerivedData" / ("GameModules-" + checkout_id)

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
    cd {{kit}} && {{heavy}} swift test --scratch-path '{{scratch}}'

# FILTER に当たるテストだけを走らせる（swift test --filter）
test-fast FILTER:
    cd {{kit}} && {{heavy}} swift test --scratch-path '{{scratch}}' --filter '{{FILTER}}'

# 代表の 1 枚を PNG に描く（OUT はリポジトリのルートからの相対パスでもよい）
preview OUT="build/preview/still.png":
    mkdir -p "$(dirname '{{absolute_path(OUT)}}')"
    cd {{kit}} && {{heavy}} swift run --scratch-path '{{scratch}}' GamePreview still '{{absolute_path(OUT)}}'

# 決めてある場面をすべて PNG に描き、OUT のディレクトリに書き出す
scenarios OUT="build/preview":
    mkdir -p '{{absolute_path(OUT)}}'
    cd {{kit}} && {{heavy}} swift run --scratch-path '{{scratch}}' GamePreview scenarios '{{absolute_path(OUT)}}'

# 決めてある場面を 1 つだけ PNG に描く（NAME は just scenario-names が出す名前）
scenario NAME OUT="build/preview":
    mkdir -p '{{absolute_path(OUT)}}'
    cd {{kit}} && {{heavy}} swift run --scratch-path '{{scratch}}' GamePreview scenario '{{NAME}}' '{{absolute_path(OUT)}}'

# 決めてある場面の名前を出す
scenario-names:
    cd {{kit}} && {{heavy}} swift run --scratch-path '{{scratch}}' GamePreview list

# アプリを iOS Simulator 向けにビルドする（署名なし。特定の端末は要らない）。Apple シリコン用だけを作る。Intel 用も含めたビルドは CI がする
build: generate
    {{heavy}} xcodebuild build -project HaruMadeYukikaki.xcodeproj -scheme HaruMadeYukikaki -destination 'generic/platform=iOS Simulator' ARCHS=arm64 CODE_SIGNING_ALLOWED=NO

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
    rm -rf .build {{kit}}/.build build DerivedData HaruMadeYukikaki.xcodeproj '{{scratch}}'
