#!/bin/ash
# shellcheck shell=dash
set -eu

# 僅允許以 hath (1000:1000) 執行
if [ "$(id -u):$(id -g)" != "1000:1000" ]; then
  echo "錯誤：此容器僅支援以 hath (1000:1000) 執行，目前為 $(id -u):$(id -g)" >&2
  exit 1
fi

# 檢查必要環境變數
if [ -z "${HATH_CLIENT_ID:-}" ] || [ -z "${HATH_CLIENT_KEY:-}" ]; then
  echo "錯誤：請設置 HATH_CLIENT_ID 和 HATH_CLIENT_KEY 環境變數"
  exit 1
fi

# 設定 UMASK（若有）
case "${UMASK:-}" in
  '') ;;
  [0-7] | [0-7][0-7] | [0-7][0-7][0-7] | [0-7][0-7][0-7][0-7])
    umask "$UMASK"
    ;;
  *)
    echo "錯誤：UMASK 格式錯誤"
    exit 1
    ;;
esac

# 確保資料夾存在
for dir in cache data download log tmp; do
  mkdir -p "/hath/$dir"
done

# 檢查資料夾是否可寫，避免權限不符時才在 Java 啟動後才失敗
for dir in cache data download log tmp; do
  if [ ! -w "/hath/$dir" ]; then
    echo "錯誤：/hath/$dir 沒有寫入權限"
    echo "請確認 host 端掛載目錄的擁有者為 1000:1000"
    echo "可在 host 上執行：sudo chown -R 1000:1000 ./cache ./data ./download ./log ./tmp"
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

exec java -jar "/hath/HentaiAtHome.jar" \
  "$@" \
  --cache-dir="/hath/cache" \
  --data-dir="/hath/data" \
  --download-dir="/hath/download" \
  --log-dir="/hath/log" \
  --temp-dir="/hath/tmp"
