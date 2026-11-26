#!/usr/bin/env bash
# Arma addons/google_sign_in/bin/GoogleSignIn.aar (plugin de Android para Godot).
# Necesita un JDK (javac 11+) y estos jars para compilar (no se suben a git):
#   ANDROID_JAR   android.jar de la SDK (platforms/android-36/android.jar)
#   GODOT_AAR     android/build/libs/release/godot-lib.template_release.aar del proyecto
#   CRED_AAR      androidx.credentials:credentials (.aar, del caché de Gradle)
#   GOOGLEID_AAR  com.google.android.libraries.identity.googleid:googleid (.aar)
# Uso: ANDROID_JAR=... GODOT_AAR=... CRED_AAR=... GOOGLEID_AAR=... ./build.sh
set -euo pipefail
cd "$(dirname "$0")"
OUT="$(mktemp -d)"
trap 'rm -rf "$OUT"' EXIT
mkdir -p "$OUT/libs" "$OUT/classes" "$OUT/aar"
for a in "$GODOT_AAR" "$CRED_AAR" "$GOOGLEID_AAR"; do
  unzip -o -q -p "$a" classes.jar > "$OUT/libs/$(basename "$a" .aar).jar"
done
CP="$ANDROID_JAR:$(ls "$OUT"/libs/*.jar | tr '\n' ':')"
javac --release 11 -encoding UTF-8 -Xlint:-options -cp "$CP" -d "$OUT/classes" src/com/wasabi/linajeroto/signin/*.java
(cd "$OUT/classes" && zip -q -r -X "$OUT/aar/classes.jar" .)
cp AndroidManifest.xml proguard.txt "$OUT/aar/"
: > "$OUT/aar/R.txt"
DEST="../../addons/google_sign_in/bin/GoogleSignIn.aar"
rm -f "$DEST"
(cd "$OUT/aar" && zip -q -X "$(cd - >/dev/null && pwd)/$DEST" AndroidManifest.xml classes.jar proguard.txt R.txt)
echo "Listo: $DEST"
