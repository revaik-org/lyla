#!/bin/sh
# scripts/build-linux.sh   builds build/lyla/ for this Linux computer: the window, TinyASR, the pictures
# and `lyla-app`, which starts it. `./lyla build` runs this after the checks.
set -eu
cd "$(dirname "$0")/.."
out=build/lyla
mkdir -p "$out/pictures"
blood build lyla.main -o "$out/lyla-window" &
window=$!
cargo build --release --quiet --manifest-path ears-tiny/Cargo.toml
wait "$window"
cp ears-tiny/target/release/ears-tiny "$out/ears-tiny"
cp assets/pictures/*.rgba "$out/pictures/"
cp assets/icon.svg "$out/lyla.svg"
# Lyla finds ears-tiny, claude and t3 on PATH, so the folder and the usual places go first.
cat > "$out/lyla-app" <<EOF
#!/bin/sh
# The checkout it was built in, so a copy elsewhere can still update.
LYLA_SOURCE="$PWD"
LYLA_COMMIT=$(git rev-parse --short=7 HEAD 2>/dev/null || true)
export LYLA_SOURCE LYLA_COMMIT
EOF
cat >> "$out/lyla-app" <<'EOF'
here=$(cd "$(dirname "$0")" && pwd)
export PATH="$here:$HOME/.t3/bin:$HOME/.local/bin:/usr/local/bin:/usr/bin:/bin:$PATH"
LYLA_APP=$here
export LYLA_APP
LYLA_MAC=$(hostname 2>/dev/null || echo Linux)
export LYLA_MAC
exec "$here/lyla-window" "$@"
EOF
chmod +x "$out/lyla-app"
echo "Built $PWD/$out"
