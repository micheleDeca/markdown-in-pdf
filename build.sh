#!/bin/bash
# Compila "Markdown in PDF" e la installa in ~/Applications
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Markdown in PDF"
DEST="$HOME/Applications/$APP_NAME.app"
BUILD="$(mktemp -d)"

echo "→ Controllo il Mac…"
MACOS_VERSION="$(sw_vers -productVersion)"
if [ "${MACOS_VERSION%%.*}" -lt 14 ]; then
    echo "✗ Serve macOS 14 (Sonoma) o successivo. Questo Mac ha macOS $MACOS_VERSION."
    exit 1
fi
ARCH="$(uname -m)"   # arm64 = chip Apple, x86_64 = Intel

if ! xcrun --find swiftc >/dev/null 2>&1; then
    echo "✗ Mancano gli strumenti da riga di comando di Xcode. Esegui:  xcode-select --install"
    echo "  poi rilancia questo script."
    exit 1
fi

BREW="$(command -v brew || true)"
if [ -z "$BREW" ] && [ -x /opt/homebrew/bin/brew ]; then BREW=/opt/homebrew/bin/brew; fi
if [ -z "$BREW" ] && [ -x /usr/local/bin/brew ]; then BREW=/usr/local/bin/brew; fi

for tool in pandoc typst; do
    if ! command -v "$tool" >/dev/null 2>&1 && [ ! -x "/opt/homebrew/bin/$tool" ] && [ ! -x "/usr/local/bin/$tool" ]; then
        if [ -z "$BREW" ]; then
            echo "✗ Manca $tool e Homebrew non è installato."
            echo "  Installa Homebrew da https://brew.sh e rilancia questo script."
            exit 1
        fi
        echo "→ Installo $tool con Homebrew…"
        "$BREW" install "$tool"
    fi
done

echo "→ Compilo l'app ($ARCH)…"
xcrun swiftc -O -swift-version 5 -parse-as-library \
    -target "${ARCH}-apple-macos14.0" \
    MarkdownInPDF.swift -o "$BUILD/MarkdownInPDF"

echo "→ Disegno l'icona…"
if xcrun swift icon.swift "$BUILD/AppIcon.iconset" >/dev/null 2>&1 \
   && iconutil -c icns "$BUILD/AppIcon.iconset" -o "$BUILD/AppIcon.icns" >/dev/null 2>&1; then
    HAS_ICON=1
else
    echo "  (icona saltata, l'app funziona lo stesso)"
    HAS_ICON=0
fi

echo "→ Preparo il tema COLLAB (Python + Chromium, la prima volta ci vuole qualche minuto)…"
SUPPORT="$HOME/Library/Application Support/Markdown in PDF"
COLLAB_OK=0
if [ -d collab-md2pdf ]; then
    PY=""
    for candidate in /opt/homebrew/bin/python3 /usr/local/bin/python3 /usr/bin/python3; do
        if [ -x "$candidate" ]; then PY="$candidate"; break; fi
    done
    if [ -n "$PY" ]; then
        mkdir -p "$SUPPORT"
        if (
            set -e
            [ -x "$SUPPORT/venv/bin/python" ] || "$PY" -m venv "$SUPPORT/venv"
            "$SUPPORT/venv/bin/python" -m pip install -q --upgrade pip
            "$SUPPORT/venv/bin/python" -m pip install -q -r collab-md2pdf/requirements.txt
            "$SUPPORT/venv/bin/python" -m playwright install chromium
        ); then
            COLLAB_OK=1
        fi
    fi
fi
if [ "$COLLAB_OK" = 0 ]; then
    echo "  (tema COLLAB non disponibile: gli altri temi funzionano lo stesso)"
fi

echo "→ Creo l'app in ${DEST}…"
rm -rf "$DEST"
mkdir -p "$DEST/Contents/MacOS" "$DEST/Contents/Resources"
cp "$BUILD/MarkdownInPDF" "$DEST/Contents/MacOS/"
cp Info.plist "$DEST/Contents/"
if [ "$HAS_ICON" = 1 ]; then
    cp "$BUILD/AppIcon.icns" "$DEST/Contents/Resources/"
fi
if [ -d collab-md2pdf ]; then
    cp -R collab-md2pdf "$DEST/Contents/Resources/"
fi
xattr -cr "$DEST" >/dev/null 2>&1 || true   # toglie la "quarantena" dei file scaricati
codesign --force --sign - "$DEST" >/dev/null 2>&1 || true
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$DEST" >/dev/null 2>&1 || true
/System/Library/CoreServices/pbs -update >/dev/null 2>&1 || true
rm -rf "$BUILD"

echo "✓ Fatto! Apro l'app…"
open "$DEST"
