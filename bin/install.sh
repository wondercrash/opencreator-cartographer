#!/bin/sh
# Install and update script: installs the Cartographer Python package for
# Klippy and links /dev/cartographer.
#
# oc-plugin runs it with the OC_* variables set. It can also be run by hand,
# `sh /usr/data/opencreator/plugins/cartographer/bin/install.sh`, for example to
# reinstall the package: the paths then default to the printer's.

PACKAGE="cartographer3d-plugin"

here=$(cd "$(dirname "$0")" && pwd)
# klippy/cartographer.py checks the installed package against the same file
VERSION=$(cat "$here/../package-version") || exit 1
OC_PLUGIN_DIR=${OC_PLUGIN_DIR:-$(dirname "$here")}
OC_PLUGIN_ID=${OC_PLUGIN_ID:-$(basename "$OC_PLUGIN_DIR")}
OC_PLUGIN_DATA=${OC_PLUGIN_DATA:-$(dirname "$OC_PLUGIN_DIR")/.data/$OC_PLUGIN_ID}
OC_KLIPPER_DIR=${OC_KLIPPER_DIR:-/usr/data/opencreator/klipper/klipper}

python="$(dirname "$OC_KLIPPER_DIR")/klippy-env/bin/python"
site="$OC_PLUGIN_DATA/site"

fail() {
    echo "error: $*" >&2
    exit 1
}

[ -x "$python" ] || fail "no Klippy Python at $python"

# Checked before anything is downloaded or changed: Klipper wouldn't start
# with the plugin's config on a Kalico that can't have a second probe next to
# [probe], and Cartographer doesn't load without numpy
grep -q '^class ProbeList' "$OC_KLIPPER_DIR/klippy/extras/probe.py" 2>/dev/null ||
    fail "this Kalico ($OC_KLIPPER_DIR) doesn't support more than one probe; update OpenCreator first"
grep -q '^class ProbeCompensation' "$OC_KLIPPER_DIR/klippy/extras/axis_twist_compensation.py" 2>/dev/null ||
    fail "this Kalico ($OC_KLIPPER_DIR) can't correct one probe to match another; update OpenCreator first"
"$python" -c 'import numpy' 2>/dev/null || fail "Klippy's Python ($python) has no numpy, which Cartographer needs"

mkdir -p "$OC_PLUGIN_DATA" || fail "can't create $OC_PLUGIN_DATA"

# A swap cut short by a power cut left the old package aside: put it back
if [ ! -e "$site" ] && [ -d "$site.old" ]; then
    mv "$site.old" "$site"
fi

# pip: Klippy's own if it has one, else the copy bundled with Python's
# ensurepip, run straight from its wheel
if "$python" -m pip --version >/dev/null 2>&1; then
    set -- "$python" -m pip
else
    wheel=$("$python" -c '
import ensurepip, glob, os
found = sorted(glob.glob(os.path.join(os.path.dirname(ensurepip.__file__), "_bundled", "pip-*.whl")))
print(found[-1] if found else "")
' 2>/dev/null)
    [ -n "$wheel" ] || fail "Klippy's Python has no pip and no bundled pip wheel"
    set -- "$python" "$wheel/pip"
fi

echo "Installing $PACKAGE $VERSION into $site"
rm -rf "$site.new"
# Wheels only: nothing can be built on the printer. No cache: the root
# filesystem is small and the package is only downloaded on install and update.
"$@" install --target "$site.new" --upgrade --only-binary=:all: --no-cache-dir \
    --disable-pip-version-check --no-input --root-user-action=ignore \
    "$PACKAGE==$VERSION" || { rm -rf "$site.new"; fail "pip couldn't install $PACKAGE $VERSION"; }

# cartographer.extra needs Klippy's modules, so only the package itself and its
# dependency can be checked here
got=$("$python" -c '
import sys
sys.path.insert(0, sys.argv[1])
import numpy, typing_extensions, cartographer
print(cartographer.__version__)
' "$site.new") || { rm -rf "$site.new"; fail "the installed package doesn't import"; }
[ "$got" = "$VERSION" ] || { rm -rf "$site.new"; fail "installed version is $got, expected $VERSION"; }

rm -rf "$site.old"
if [ -e "$site" ]; then
    mv "$site" "$site.old" || fail "can't move the old package aside"
fi
mv "$site.new" "$site" || fail "can't move the new package into place"
rm -rf "$site.old"
echo "Installed $PACKAGE $got"

sh "$here/serial-link.sh" --once
exit 0
