#!/bin/bash
# Sets up Godot 4.8 + Android export on a Linux machine.
set -e
GODOT_VER="4.8-stable"
ROOT="$HOME/godot-android"
mkdir -p "$ROOT" && cd "$ROOT"

# 1. Godot 4.8 binary
if [ ! -f Godot_v${GODOT_VER}_linux.x86_64 ]; then
  curl -sL -o g.zip "https://github.com/godotengine/godot/releases/download/${GODOT_VER}/Godot_v${GODOT_VER}_linux.x86_64.zip"
  unzip -o -q g.zip && rm g.zip
fi
GODOT="$ROOT/Godot_v${GODOT_VER}_linux.x86_64"
chmod +x "$GODOT"

# 2. Export templates (only the Android parts, to save space)
TPL="$HOME/.local/share/godot/export_templates/${GODOT_VER%-stable}.stable"
mkdir -p "$TPL"
if [ ! -f "$TPL/android_debug.apk" ]; then
  curl -sL -o t.tpz "https://github.com/godotengine/godot/releases/download/${GODOT_VER}/Godot_v${GODOT_VER}_export_templates.tpz"
  unzip -o -q t.tpz "templates/android_debug.apk" "templates/android_release.apk" "templates/version.txt" -d .
  mv templates/* "$TPL"/ && rm -rf templates t.tpz
fi

# 3. JDK 17
if [ ! -d "$ROOT/jdk" ]; then
  curl -sL -o jdk.tar.gz "https://api.adoptium.net/v3/binary/latest/17/ga/linux/x64/jdk/hotspot/normal/eclipse"
  mkdir -p jdk && tar xzf jdk.tar.gz -C jdk --strip-components=1 && rm jdk.tar.gz
fi
export JAVA_HOME="$ROOT/jdk"
export PATH="$JAVA_HOME/bin:$PATH"

# 4. Android SDK (Godot 4.8 needs build-tools 36.1.0 and platform 36)
if [ ! -x "$ROOT/sdk/cmdline-tools/latest/bin/sdkmanager" ]; then
  curl -sL -o cmdline.zip "https://dl.google.com/android/repository/commandlinetools-linux-11076708_latest.zip"
  unzip -q -o cmdline.zip -d sdk && mkdir -p sdk/cmdline-tools/latest
  mv sdk/cmdline-tools/* sdk/cmdline-tools/latest/ 2>/dev/null || true
fi
SDKM="$ROOT/sdk/cmdline-tools/latest/bin/sdkmanager"
yes | $SDKM --sdk_root="$ROOT/sdk" --licenses >/dev/null 2>&1 || true
$SDKM --sdk_root="$ROOT/sdk" "platform-tools" "platforms;android-36" "build-tools;36.1.0" >/dev/null 2>&1

# 5. Debug keystore
if [ ! -f "$ROOT/debug.keystore" ]; then
  keytool -genkeypair -keystore "$ROOT/debug.keystore" -storepass android -keypass android \
    -alias androiddebugkey -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US" >/dev/null 2>&1
fi

# 6. Godot editor settings for the Android paths
CFG="$HOME/.config/godot"; mkdir -p "$CFG"
cat > "$CFG/editor_settings-4.8.tres" <<EOS
[gd_resource type="EditorSettings" format=3]

[resource]
export/android/java_sdk_path = "$JAVA_HOME"
export/android/android_sdk_path = "$ROOT/sdk"
export/android/debug_keystore = "$ROOT/debug.keystore"
export/android/debug_keystore_user = "androiddebugkey"
export/android/debug_keystore_pass = "android"
EOS

# 7. Smoke test
mkdir -p "$ROOT/smoke" && cd "$ROOT/smoke"
printf 'config_version=5\n[application]\nconfig/name="s"\nrun/main_scene="res://m.tscn"\n[rendering]\ntextures/vram_compression/import_etc2_astc=true\n' > project.godot
printf '[gd_scene format=3]\n[node name="M" type="Node"]\n' > m.tscn
GODOT_SILENCE_ROOT_WARNING=1 "$GODOT" --headless --path . --import >/dev/null 2>&1 || true
echo "SETUP DONE. Godot: $GODOT"
echo "Export with: GODOT_SILENCE_ROOT_WARNING=1 \"$GODOT\" --headless --path <project> --export-debug \"Android\" build/app.apk"
