#!/usr/bin/env bash
# Google Play takes only apps whose native libraries fit phones with 16 KB
# memory pages. Fails and names each library of the app bundle that does not.
#
#   check_page_size.sh app-release.aab
set -euo pipefail

folder=$(mktemp -d)
trap 'rm -rf "$folder"' EXIT
unzip -q "$1" 'base/lib/arm64-v8a/*' 'base/lib/x86_64/*' -d "$folder"

bad=0
while IFS= read -r library; do
  for alignment in $(readelf -lW "$library" | awk '$1 == "LOAD" {print $NF}'); do
    if ((alignment < 16384)); then
      echo "::error::${library#"$folder"/} is aligned to $alignment, not 16384."
      bad=1
      break
    fi
  done
done < <(find "$folder" -name '*.so')
exit "$bad"
