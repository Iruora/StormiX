#!/bin/sh
# Rebuilds and signs the apk index: index-apk.sh SITE KEY_FILE
# Runs on Alpine (apk index and abuild-sign). KEY_FILE must be named stormix.rsa
# so the index names the public key users install as /etc/apk/keys/stormix.rsa.pub.
set -eu
site=$1 key=$2
dir="$site/apk/x86_64"
[ -d "$dir" ] || { echo "No apk packages yet"; exit 0; }
apk add --no-cache abuild > /dev/null
rm -f "$dir/APKINDEX.tar.gz"
apk index --allow-untrusted --rewrite-arch x86_64 -d "Stormix" -o "$dir/APKINDEX.tar.gz" "$dir"/*.apk
abuild-sign -k "$key" -p stormix.rsa.pub "$dir/APKINDEX.tar.gz"
echo "apk index signed"
