#!/usr/bin/env bash
# Builds a signed AeroSpace.app and aerospace CLI into .release, and optionally installs them.
cd "$(dirname "$0")/.."
source ./script/setup.sh

install=0
while test $# -gt 0; do
	case $1 in
		--install) install=1; shift ;;
		*) echo "Unknown option $1" > /dev/stderr; exit 1 ;;
	esac
done

identity="${AEROSPACE_CODESIGN_IDENTITY:-}"
if test -z "$identity"; then
	identity=$(/usr/bin/security find-identity -v -p codesigning | /usr/bin/awk '/"Apple Development: / { print $2; exit }')
fi
if test -z "$identity"; then
	echo "No signing identity. Set AEROSPACE_CODESIGN_IDENTITY to a codesigning identity name or hash." > /dev/stderr
	exit 1
fi

upstream_tag=$(git describe --tags --abbrev=0 --match 'v*' HEAD)
build_version="${upstream_tag#v}-alberto"

./generate.sh

build_info_file="$PWD/.build-info.txt"
printf '%s\n%s\n%s\n' "$build_version" "$(git rev-parse HEAD)" "$(git rev-parse --short HEAD)" > "$build_info_file"

rm -rf .release && mkdir .release

# Upstream's CLI script aborts after stripping rpaths when there is nothing to strip, so its
# exit status is ignored here and the result is checked and signed below.
./script/build-release-cli.sh --build-info-file "$build_info_file" --codesign-identity "$identity" > .release/build-cli.log 2>&1 || true
if ! test -x .release/aerospace; then
	echo "CLI build failed. See .release/build-cli.log" > /dev/stderr
	exit 1
fi
/usr/bin/codesign --force -s "$identity" .release/aerospace

./script/build-release-app.sh \
	--build-info-file "$build_info_file" \
	--build-version "$build_version" \
	--codesign-identity "$identity" > .release/build-app.log 2>&1 || {
	echo "App build failed. See .release/build-app.log" > /dev/stderr
	exit 1
}

/usr/bin/codesign --verify --strict .release/aerospace
/usr/bin/codesign --verify --deep --strict .release/AeroSpace.app
echo "Built $build_version ($(git rev-parse --short HEAD)) in .release"

if test $install = 1; then
	app_dir=/Applications/AeroSpace.app
	cli_path=/opt/homebrew/bin/aerospace
	if test -L "$cli_path" && /usr/bin/readlink "$cli_path" | /usr/bin/grep -q Caskroom; then
		echo "The Homebrew cask is still installed. Run 'brew uninstall --cask aerospace' first." > /dev/stderr
		exit 1
	fi
	/usr/bin/osascript -e 'quit app "AeroSpace"' 2> /dev/null || true
	for _ in 1 2 3 4 5 6 7 8 9 10; do
		/usr/bin/pgrep -x AeroSpace > /dev/null || break
		/bin/sleep 0.5
	done
	# The AppleScript quit needs Automation permission for the calling app. Fall back to a signal.
	if /usr/bin/pgrep -x AeroSpace > /dev/null; then
		/usr/bin/pkill -x AeroSpace || true
		/bin/sleep 1
	fi
	/bin/rm -rf "$app_dir"
	/bin/cp -R .release/AeroSpace.app "$app_dir"
	/bin/cp .release/aerospace "$cli_path"
	/usr/bin/open "$app_dir"
	echo "Installed $app_dir and $cli_path"
fi
