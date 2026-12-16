#!/usr/bin/env bash
# ORT's static Apple framework is one `ld -r` object (cmake/onnxruntime.cmake:500). MLAS's assembly objects (17 on
# arm64, 36 on x86_64) lack MH_SUBSECTIONS_VIA_SYMBOLS, so the merged object lacks it too and an app's linker can
# dead-strip nothing from it: the operators a reduced build drops stay in the app. This redoes that prelink without
# those objects (they go into the archive as they are), so the result keeps the flag, and keeps ORT's hiding of its
# internal symbols (protobuf, abseil).
# Usage: prelink_strippable.sh <arch build dir>/<config>/static_libraries <out .a>
set -euo pipefail
LIBS=$(cd "${1:?}" && pwd); OUT=${2:?}; W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
cd "$LIBS/temp"
flagged=(); plain=()
for o in */*.o; do if [[ $(otool -hv "$o") == *SUBSECTIONS_VIA_SYMBOLS* ]]; then flagged+=("$o"); else plain+=("$o"); fi; done
archives=(); whole=()   # an archive with such members (KleidiAI's assembly) is merged in as it is, too
for a in ../*.a; do
  if [[ $(otool -hv "$a" | grep -c OBJECT) == $(otool -hv "$a" | grep -c SUBSECTIONS_VIA_SYMBOLS) ]]; then archives+=("$a"); else whole+=("$(cd .. && pwd)/$(basename "$a")"); fi
done
/usr/bin/ld -r -o "$W/as_ort.o" "${flagged[@]}" "${archives[@]}"   # ORT's own prelink: hidden symbols become local
# The objects left out may use hidden symbols of the prelinked ones (on x86_64 MLAS's assembly reads MlasErfConstants,
# MlasExpConstants and others). Prelink again keeping hidden symbols, then make local all but ORT's own externals and those few.
/usr/bin/ld -r -keep_private_externs -o "$W/prelinked_objects.o" "${flagged[@]}" "${archives[@]}"
nm -gUj "$W/as_ort.o" | sort -u > "$W/externals.txt"
nm -uj ${plain[@]+"${plain[@]}"} ${whole[@]+"${whole[@]}"} 2>/dev/null | grep '^_' | sort -u > "$W/wanted.txt"
nm -Uj "$W/prelinked_objects.o" | sort -u | comm -12 - "$W/wanted.txt" | comm -23 - "$W/externals.txt" > "$W/kept_hidden.txt"
sort -u "$W/externals.txt" "$W/kept_hidden.txt" > "$W/keep.txt"
nmedit -s "$W/keep.txt" "$W/prelinked_objects.o"
[[ $(nm -gUj "$W/prelinked_objects.o" | sort -u | comm -3 - "$W/keep.txt" | wc -l) -eq 0 ]] || { echo "unexpected externals after nmedit" >&2; exit 1; }
echo "hidden symbols kept visible for the left-out objects: $(tr '\n' ' ' < "$W/kept_hidden.txt")"
rm "$W/as_ort.o" "$W"/*.txt
[[ $(otool -hv "$W/prelinked_objects.o") == *SUBSECTIONS_VIA_SYMBOLS* ]] || { echo "the prelinked object is still not strippable" >&2; exit 1; }
i=0; for o in ${plain[@]+"${plain[@]}"}; do cp "$o" "$W/asm$((i++))_$(basename "$o")"; done   # unique member names
cd - >/dev/null; rm -f "$OUT"; /usr/bin/libtool -static -o "$OUT" "$W"/*.o ${whole[@]+"${whole[@]}"}   # bash 3.2: an empty array is unbound under set -u
echo "$OUT: ${#flagged[@]} objects prelinked, ${#plain[@]} assembly objects and ${#whole[@]} archives (${whole[*]+${whole[*]##*/}}) kept as members"
