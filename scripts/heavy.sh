#!/usr/bin/env bash
# 重いコマンド（ビルド、テスト、描画検査）を、この Mac で一度に 1 つだけ走らせる。
#
#   scripts/heavy.sh COMMAND [ARG...]
#
# 複数のエージェントが同時にビルドすると、メモリが足りなくなって全部が遅くなる。
# ロックはリポジトリごとではなく Mac（ユーザー）ごとに 1 つなので、worktree や、同じ
# スクリプトを持つほかのゲームのリポジトリとも順番を待ち合う。
#
# ロックは COMMAND 自身が開いたままのファイルで持つ。途中で強制終了しても OS が外すので
# 後始末は要らず、ロックのファイルが残っていても次の実行の邪魔にならない。
#
# 終了コードは COMMAND のもの。引数がなければ 64、待ち時間の上限を過ぎたら 75。
# lockf の無い環境（Linux など）では、順番を待たずにそのまま走らせる。
#
# 環境変数: HEAVY_LOCK_FILE（ロックの場所）、HEAVY_WAIT_SECONDS（待つ上限。既定は 1800）
set -euo pipefail

if [ $# -eq 0 ]; then
    echo "heavy: no command given" >&2
    echo "usage: scripts/heavy.sh COMMAND [ARG...]" >&2
    exit 64
fi

if ! command -v lockf >/dev/null 2>&1; then
    exec "$@"
fi

# TMPDIR はサンドボックスごとに変わることがあるので使わない。
LOCK_FILE=${HEAVY_LOCK_FILE:-/tmp/heavy-build-$(id -u).lock}
WAIT_SECONDS=${HEAVY_WAIT_SECONDS:-1800}

if ! { exec 9>>"${LOCK_FILE}"; } 2>/dev/null; then
    echo "heavy: cannot open the lock file ${LOCK_FILE}; running without waiting for other builds" >&2
    exec "$@"
fi

if ! lockf -s -t 0 9; then
    echo "heavy: another build or test is running on this Mac; waiting up to ${WAIT_SECONDS}s for: $*" >&2
    if ! lockf -s -t "${WAIT_SECONDS}" 9; then
        echo "heavy: gave up after ${WAIT_SECONDS}s; the command was not run: $*" >&2
        echo "See what holds the lock: \`lsof ${LOCK_FILE}\`" >&2
        exit 75
    fi
fi

exec "$@"
