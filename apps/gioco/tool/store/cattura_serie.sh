#!/usr/bin/env bash
# Da apps/gioco. Un processo di test isolato per lingua, due in parallelo.
set -euo pipefail
tmp=$(mktemp -d test/store_assets/scatti_XXXXXXXX)
trap 'for l in it en es fr pt de; do if test -f "$tmp/$l.dart"; then unlink "$tmp/$l.dart"; fi; done; rmdir "$tmp"' EXIT
if [ "$#" -eq 0 ]; then set -- it en es fr pt de; fi
for l in "$@"; do
  case $l in it|en|es|fr|pt|de) ;; *) echo "Lingua non supportata"; exit 1 ;; esac
  printf "import '../catture.dart' as store;\nvoid main() => store.cattura('%s');\n" "$l" > "$tmp/$l.dart"
done
flutter --no-version-check test --no-pub -j "${PARALLELI:-2}" -r expanded "$tmp"/*.dart
