#!/bin/sh
# Rebuilds assets/agents/ from pinned sources: the agent logos shown on the
# right of a banner. NOTICE.md records where each one came from and whose
# mark it is; keep the two in step.
#
# Files are copied byte for byte, never resized or recoloured. A logo whose
# colours only read on one background gets a second file in dark/, which
# the plugin uses when macOS is in dark mode.
#
# xAI's zip sits behind a Cloudflare check that curl can't pass, so it has
# to be downloaded in a browser and passed in with --xai-zip.

set -eu

LOBE_VERSION=1.97.1
LOBE_URL="https://registry.npmjs.org/@lobehub/icons-static-png/-/icons-static-png-${LOBE_VERSION}.tgz"
LOBE_SHA256=2e7ad23a41ea3b56104310962fe19b2a2c3bc80766e5ec891c80bcc5b4abb37e

KILO_COMMIT=7d977bce994af36f0edf752cb53e3aefc7aeb214
KILO_PATH=packages/kilo-vscode/assets/icons/kilo-light.png
KILO_URL="https://raw.githubusercontent.com/Kilo-Org/kilocode/${KILO_COMMIT}/${KILO_PATH}"
KILO_SHA256=fa0f39f2409d31fd5e5b132fc9f533d57c879f6e22bdd0f21e250cd987b2ffeb
KILO_DARK_PATH=packages/kilo-vscode/assets/icons/kilo-dark.png
KILO_DARK_URL="https://raw.githubusercontent.com/Kilo-Org/kilocode/${KILO_COMMIT}/${KILO_DARK_PATH}"
KILO_DARK_SHA256=fa6334f8b85fd14fbd9a28d4e72eb245e4dd93c77281fab90d9c7de00b676724

# The same file omp.sh serves as its favicon.
OMP_COMMIT=67e3ac158b31c811b126d7e0e201ce62c60001b7
OMP_PATH=packages/collab-web/public/favicon-512x512.png
OMP_URL="https://raw.githubusercontent.com/can1357/oh-my-pi/${OMP_COMMIT}/${OMP_PATH}"
OMP_SHA256=5c164109c9b19ca5a03e1e4ab22e7ce2fabeebe87190d10e39375221f8391764

MAKI_COMMIT=4c0dbbb139e30a75c1682a18a54aa2ed0ca2adbb
MAKI_PATH=site/android-chrome-512x512.png
MAKI_URL="https://raw.githubusercontent.com/tontinton/maki/${MAKI_COMMIT}/${MAKI_PATH}"
MAKI_SHA256=6a87d145e2bf304ecd6050abb168d6007672163285d30b1ac4c9b8dc7d61b56f

XAI_URL="https://data.x.ai/logos/SpaceXAI_Grok_Assets.zip"
XAI_SHA256=db9129acd4efc4c2202d25afe31b70281a79f8507f75520ab5e6b3356895a7e9

# label, then the LobeHub file for a light background, then the one for a
# dark background if it differs. The label is the agent name Herdr reports,
# which isn't always LobeHub's name: `copilot.png` there is Microsoft's.
LOBE_MAP="
agy        antigravity-color
amp        amp-color
claude     claude-color
cline      cline            cline
codex      codex-color
copilot    githubcopilot    githubcopilot
cursor     cursor           cursor
devin      devin-color
gemini     gemini-color
hermes     hermesagent      hermesagent
kimi       kimi             kimi
kiro       kiro-color
mastracode mastra           mastra
opencode   opencode         opencode
pi         pi               pi
qodercli   qoder-color      qoder-color
qwen       qwen-color
"

usage() {
    cat <<'EOF'
usage: tools/fetch-icons.sh --xai-zip PATH [--lobe-tgz PATH]

  --xai-zip PATH   xAI's logo pack, downloaded in a browser from
                   https://data.x.ai/logos/SpaceXAI_Grok_Assets.zip
  --lobe-tgz PATH  an already-downloaded LobeHub tarball

Every source is pinned by a sha256 at the top of this script.
EOF
}

die() { printf 'fetch-icons.sh: %s\n' "$*" >&2; exit 1; }

xai_zip=
lobe_tgz=
while [ $# -gt 0 ]; do
    case "$1" in
        --xai-zip) [ $# -ge 2 ] || die "--xai-zip needs a path"; xai_zip=$2; shift 2 ;;
        --lobe-tgz) [ $# -ge 2 ] || die "--lobe-tgz needs a path"; lobe_tgz=$2; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) usage >&2; die "unknown argument: $1" ;;
    esac
done
[ -n "$xai_zip" ] || { usage >&2; die "--xai-zip is required"; }
[ -f "$xai_zip" ] || die "$xai_zip not found"

root=$(cd "$(dirname "$0")/.." && pwd)
out="$root/assets/agents"

work=$(mktemp -d "${TMPDIR:-/tmp}/herdr-nudge-icons.XXXXXX")
trap 'rm -rf "$work"' EXIT

check_hash() {
    have=$(shasum -a 256 "$1" | awk '{ print $1 }')
    [ "$2" = "$have" ] || die "$3: expected sha256 $2, got $have"
}

if [ -n "$lobe_tgz" ]; then
    cp "$lobe_tgz" "$work/lobe.tgz"
else
    curl -fLSs -o "$work/lobe.tgz" "$LOBE_URL" || die "could not download $LOBE_URL"
fi
check_hash "$work/lobe.tgz" "$LOBE_SHA256" "LobeHub $LOBE_VERSION"
tar -xzf "$work/lobe.tgz" -C "$work"

fetch() {
    curl -fLSs -o "$1" "$2" || die "could not download $2"
    check_hash "$1" "$3" "$4"
}
fetch "$work/kilo.png" "$KILO_URL" "$KILO_SHA256" "Kilo $KILO_PATH"
fetch "$work/kilo-dark.png" "$KILO_DARK_URL" "$KILO_DARK_SHA256" "Kilo $KILO_DARK_PATH"
fetch "$work/omp.png" "$OMP_URL" "$OMP_SHA256" "oh-my-pi $OMP_PATH"
fetch "$work/maki.png" "$MAKI_URL" "$MAKI_SHA256" "Maki $MAKI_PATH"

check_hash "$xai_zip" "$XAI_SHA256" "xAI logo pack"
unzip -q "$xai_zip" -d "$work/xai"
xai="$work/xai/SpaceXAI_Grok_Assets"

# Built beside the sources and moved into place only once complete, so a
# copy that fails leaves the old icons as they were.
new="$work/agents"
mkdir -p "$new/dark"

echo "$LOBE_MAP" | while read -r label light dark; do
    [ -n "$label" ] || continue
    cp "$work/package/light/$light.png" "$new/$label.png"
    if [ -n "$dark" ]; then
        cp "$work/package/dark/$dark.png" "$new/dark/$label.png"
    fi
done

# Kilo's letters are cut out of the tile, not white, so they take the
# banner's colour. The black tile is for a light banner, the white one for
# a dark banner.
cp "$work/kilo.png" "$new/kilo.png"
cp "$work/kilo-dark.png" "$new/dark/kilo.png"
# A dark tile with only its corners transparent.
cp "$work/omp.png" "$new/omp.png"
# White rice and a black roll, both outlined, so either background loses
# only part of it. Maki has no second version for dark mode.
cp "$work/maki.png" "$new/maki.png"
# xAI names these by the logo's colour: Dark is the black one, for a light
# background.
cp "$xai/Grok_Logomark_Dark.png" "$new/grok.png"
cp "$xai/Grok_Logomark_Light.png" "$new/dark/grok.png"

rm -rf "$out"
mkdir -p "$(dirname "$out")"
mv "$new" "$out"

# Every file's row in NOTICE.md names its path and its sha256, so a changed
# file means the NOTICE needs a new row.
stale=0
for path in "$out"/*.png "$out"/dark/*.png; do
    rel=${path#"$root/"}
    hash=$(shasum -a 256 "$path" | awk '{ print $1 }')
    if ! grep -F "\`$rel\`" "$root/NOTICE.md" | grep -qF "\`$hash\`"; then
        printf 'NOTICE.md has no row for %s with sha256 %s\n' "$rel" "$hash" >&2
        stale=1
    fi
done
[ "$stale" -eq 0 ] || die "update NOTICE.md for the files above"
echo "assets/agents rebuilt; NOTICE.md matches every file"
