#!/usr/bin/env sh
set -e
GROUP=square
APP=certstrap
MIRROR=https://github.com/${GROUP}/${APP}/releases/download
DIR=$(mktemp -d)
trap 'rm -rf "$DIR"' EXIT

# dl <ver> <os> <arch> [optional]
# an optional platform is skipped only when upstream answers 404 for it
dl()
{
    ver=$1
    os=$2
    arch=$3
    optional=${4:-}
    platform="$os-$arch"
    url=$MIRROR/v$ver/${APP}-${platform}
    lfile=$DIR/${APP}-${ver}-${platform}

    code=$(curl -sSL --proto '=https' --tlsv1.2 -o "$lfile" -w '%{http_code}' "$url") || {
        echo "ERROR: failed to download $url" >&2
        exit 1
    }
    if [ "$code" = "404" ] && [ -n "$optional" ]; then
        echo "NOTE: $ver has no ${APP}-${platform}; skipping" >&2
        return 0
    fi
    if [ "$code" != "200" ]; then
        echo "ERROR: HTTP $code for $url" >&2
        exit 1
    fi
    sum=$(sha256sum "$lfile" | awk '{print $1}')
    if ! printf '%s' "$sum" | grep -Eq '^[0-9a-f]{64}$'; then
        echo "ERROR: bad sha256 for $url: '$sum'" >&2
        exit 1
    fi

    printf "    # %s\n" "$url"
    printf "    %s: sha256:%s\n" "$platform" "$sum"
}

dlver () {
    ver=$1
    printf "  '%s':\n" "$ver"
    dl "$ver" darwin amd64
    dl "$ver" darwin arm64 optional
    dl "$ver" linux amd64
    dl "$ver" linux arm64 optional
    dl "$ver" windows amd64
}

for v in "${@:-1.4.1}"; do
    dlver "$v"
done
