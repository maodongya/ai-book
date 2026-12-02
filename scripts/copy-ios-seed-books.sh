#!/bin/bash
# iOS 构建阶段：同步 book/ → 包内 SeedBooks，并拷贝说明书 md。
set -euo pipefail

dest="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/SeedBooks"
bash "${SRCROOT}/scripts/sync-seed-books.sh" "$dest"

manual_dest="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"
for manual in "${SRCROOT}"/Sources/AIBook/Resources/功能说明书*.md; do
  if [[ -f "$manual" ]]; then
    cp "$manual" "$manual_dest/"
  fi
done
echo "copied user manuals into ${manual_dest}"