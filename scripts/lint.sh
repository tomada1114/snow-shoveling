#!/usr/bin/env bash
# lint の入口はこの 1 本だけ。`just lint`、pre-commit、CI の lint job が同じものを呼ぶ。
# どれも確認だけで、ファイルは書き換えない（整形は `just fmt`）。
#
#   scripts/lint.sh                      リポジトリ全体を確認する
#   scripts/lint.sh --staged-tree DIR    DIR に書き出した Swift ファイルだけを確認する
#
# リポジトリ全体: swiftformat --lint、swiftlint --strict、shellcheck（scripts/ と
# .githooks/）、actionlint を順に走らせる。--staged-tree: swiftformat と swiftlint だけ。
# 前の確認が失敗しても残りは走らせ、1 つでも失敗したら終了コード 1 で終わる。
#
# ツールは素の名前で呼び、`mise exec --` は通さない。通すと mise.toml の全ツール
# （CI の Linux job が入れない macOS 専用の xcodegen も）を入れようとする。PATH に
# 載せるのは呼ぶ側の仕事: 手元は `mise exec -- scripts/lint.sh`（`just lint` が
# これを走らせる）、CI は jdx/mise-action。
set -euo pipefail

usage_error() {
    echo "lint: $1" >&2
    echo "usage: scripts/lint.sh [--staged-tree DIR]" >&2
    exit 1
}

STAGED_TREE=""
case $# in
    0) ;;
    2)
        [ "$1" = "--staged-tree" ] || usage_error "unknown argument '$1'"
        [ -d "$2" ] || usage_error "--staged-tree directory '$2' does not exist"
        # 下の cd の前に絶対パスにしておく。
        STAGED_TREE=$(cd "$2" && pwd)
        ;;
    *) usage_error "unexpected arguments: $*" ;;
esac

cd "$(dirname "$0")/.."
REPO_ROOT=$(pwd)

if [ -n "${STAGED_TREE}" ]; then
    REQUIRED_TOOLS=(swiftformat swiftlint)
else
    REQUIRED_TOOLS=(swiftformat swiftlint shellcheck actionlint)
fi
for tool in "${REQUIRED_TOOLS[@]}"; do
    if ! command -v "${tool}" >/dev/null 2>&1; then
        echo "lint: '${tool}' is not on PATH" >&2
        echo "Run it through mise: \`mise exec -- scripts/lint.sh\` or \`just lint\`" >&2
        exit 1
    fi
done

FAILED=()
run() {
    echo "==> $*"
    if ! "$@"; then
        FAILED+=("$1")
    fi
}

if [ -n "${STAGED_TREE}" ]; then
    # .swiftlint.yml の included / excluded は設定ファイルの置き場所からの相対パスなので、
    # 設定を書き出した木の根に写し、その中で走らせる。こうするとリポジトリ全体のときと
    # 同じ範囲・同じ規則で、コミットされる内容そのものを確かめられる。
    # 下の階層に置いた追加設定（例: Packages/UnreadZeroKit/Tests/.swiftlint.yml）も同じ場所に写す。
    cp "${REPO_ROOT}/.swiftformat" "${REPO_ROOT}/.swiftlint.yml" "${STAGED_TREE}/"
    while IFS= read -r -d '' nested; do
        mkdir -p "${STAGED_TREE}/$(dirname "${nested}")"
        cp "${nested}" "${STAGED_TREE}/${nested}"
    done < <(find App Packages -name .build -prune -o -name .swiftlint.yml -type f -print0)
    cd "${STAGED_TREE}"
    run swiftformat --lint .
    run swiftlint lint --strict --quiet
else
    SHELL_FILES=()
    while IFS= read -r -d '' file; do
        SHELL_FILES+=("${file}")
    done < <(find scripts .githooks -type f \( -name '*.sh' -o -path '.githooks/*' \) -print0 | sort -z)

    run swiftformat --lint .
    run swiftlint lint --strict --quiet
    run shellcheck "${SHELL_FILES[@]}"
    # PATH に shellcheck があると、actionlint は workflow の run: も確かめる。
    run actionlint
fi

if [ ${#FAILED[@]} -gt 0 ]; then
    echo "lint: failed: ${FAILED[*]}" >&2
    exit 1
fi
echo "lint: all checks passed"
