#!/bin/ash
# shellcheck shell=dash
set -eu

# 禁止以 root 使用者或 root 群組執行
uid="$(id -u)"
gid="$(id -g)"
if [ "$uid" -eq 0 ] || [ "$gid" -eq 0 ]; then
  echo "錯誤：不允許以 root 執行，目前為 $uid:$gid" >&2
  exit 1
fi

# 檢查必要環境變數
if [ -z "${HATH_CLIENT_ID:-}" ] || [ -z "${HATH_CLIENT_KEY:-}" ]; then
  echo "錯誤：請設置 HATH_CLIENT_ID 和 HATH_CLIENT_KEY 環境變數" >&2
  exit 1
fi

# 設定 UMASK（若有）
case "${UMASK:-}" in
  '') ;;
  [0-7] | [0-7][0-7] | [0-7][0-7][0-7] | [0-7][0-7][0-7][0-7])
    umask "$UMASK"
    ;;
  *)
    echo "錯誤：UMASK 格式錯誤" >&2
    exit 1
    ;;
esac

# 確保資料夾存在且可寫，避免 Java 啟動後才失敗
for dir in cache data download log tmp; do
  mkdir -p "/hath/$dir"
  if [ ! -w "/hath/$dir" ]; then
    echo "錯誤：/hath/$dir 沒有寫入權限（目前身分 $uid:$gid）" >&2
    echo "可在 host 上執行：sudo chown -R $uid:$gid ./cache ./data ./download ./log ./tmp" >&2
    exit 1
  fi
done

login_path="/hath/data/client_login"

# 若不存在則建立（用子殼層隔離 umask，避免影響腳本後續行為）
if [ ! -f "$login_path" ]; then
  (
    umask 077
    printf '%s-%s\n' "$HATH_CLIENT_ID" "$HATH_CLIENT_KEY" >"$login_path"
  )
  chmod 600 "$login_path"
fi

# 使用安全方式組合 proxy 參數
set --
[ -n "${PROXY_HOST:-}" ] && set -- "$@" "--image-proxy-host=$PROXY_HOST"
[ -n "${PROXY_TYPE:-}" ] && set -- "$@" "--image-proxy-type=$PROXY_TYPE"
[ -n "${PROXY_PORT:-}" ] && set -- "$@" "--image-proxy-port=$PROXY_PORT"

# JAVA_OPTS 以空白分隔；關閉萬用字元展開
set -f
# shellcheck disable=SC2086
exec java ${JAVA_OPTS:-} -jar "/hath/HentaiAtHome.jar" \
  "$@" \
  --cache-dir="/hath/cache" \
  --data-dir="/hath/data" \
  --download-dir="/hath/download" \
  --log-dir="/hath/log" \
  --temp-dir="/hath/tmp"
