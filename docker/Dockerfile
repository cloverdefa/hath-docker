# 第一階段
FROM alpine:3.24 AS download-hath

ARG HATH_VERSION="1.6.6"

RUN apk add --no-cache wget unzip \
    && wget https://repo.e-hentai.org/hath/HentaiAtHome_$HATH_VERSION.zip \
    && unzip HentaiAtHome_$HATH_VERSION.zip -d /tmp \
    && rm HentaiAtHome_$HATH_VERSION.zip \
    && [ -f "/tmp/HentaiAtHome.jar" ]


# 第二階段
FROM amazoncorretto:8u514-alpine3.24-jre

ARG IMAGE_VERSION

LABEL maintainer="cloverdefa <jackie@dast.tw>"
LABEL version="${IMAGE_VERSION}"
LABEL org.opencontainers.image.source="https://github.com/cloverdefa/hath-docker"

# 預設使用者 hath (1000:1000)，並預先建立資料目錄
RUN apk upgrade --no-cache \
    && addgroup -g 1000 hath \
    && adduser -D -u 1000 -G hath hath \
    && mkdir -p /hath/cache /hath/data /hath/download /hath/log /hath/tmp \
    && chown hath:hath /hath/cache /hath/data /hath/download /hath/log /hath/tmp

WORKDIR /hath

# 程式檔由 root 擁有，任何非 root 身分皆可讀取、執行，但無法修改
COPY --from=download-hath --chmod=644 /tmp/HentaiAtHome.jar /hath/
COPY --chmod=755 start/run.sh start/healthcheck.sh /hath/

VOLUME ["/hath/cache", "/hath/data", "/hath/download", "/hath/log", "/hath/tmp"]

USER hath:hath

STOPSIGNAL SIGTERM

HEALTHCHECK --interval=90s --timeout=30s --start-period=60s --retries=3 \
    CMD /hath/healthcheck.sh

ENTRYPOINT ["/hath/run.sh"]
