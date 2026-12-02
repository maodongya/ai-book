#!/usr/bin/env bash
# 将仓库 book/ 下各子文件夹的 .txt / .aibook 同步到应用内置书库。
# 用法：
#   ./scripts/sync-seed-books.sh              # 仅 Mac：Sources/AIBook/Resources/SeedBooks
#   ./scripts/sync-seed-books.sh <目标目录>   # 另拷一份（iOS 构建脚本传入 SeedBooks 路径）
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="$ROOT/book"
MAC_DEST="$ROOT/Sources/AIBook/SeedBooks"

copy_tree() {
  local dest="$1"
  rm -rf "$dest"
  mkdir -p "$dest"
  if [[ ! -d "$SRC" ]]; then
    echo "note: book/ missing — SeedBooks left empty at ${dest}"
    return 0
  fi
  local copied=0
  while IFS= read -r -d '' file; do
    local rel="${file#"$SRC"/}"
    mkdir -p "$dest/$(dirname "$rel")"
    cp "$file" "$dest/$rel"
    copied=$((copied + 1))
  done < <(find "$SRC" -mindepth 2 -type f \( -iname '*.txt' -o -iname '*.aibook' \) ! -name '.*' -print0)
  echo "synced ${copied} book(s) → ${dest}"
}

copy_tree "$MAC_DEST"
if [[ $# -gt 0 ]]; then
  copy_tree "$1"
fi
