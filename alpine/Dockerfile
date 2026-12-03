# Compile native binaries against musl (the runtime image is Alpine, so the glibc
# binaries shipped in the Ghidra release zip / built on Debian will not run there)
FROM gradle:jdk25-alpine AS builder

RUN apk add --no-cache bash curl git bison flex build-base unzip

# Override with: docker build --build-arg GHIDRA_VERSION=... --build-arg GHIDRA_DATE=... --build-arg GHIDRA_SHA=...
ARG GHIDRA_VERSION=12.2
ARG GHIDRA_DATE=20261016
ARG GHIDRA_SHA=2c2cd776db3c1f6a097ba418922378ac3649cadd5e844a6f5f088ae628a7be67
ENV VERSION=${GHIDRA_VERSION}_PUBLIC
ENV GHIDRA_URL=https://github.com/NationalSecurityAgency/ghidra/releases/download/Ghidra_${GHIDRA_VERSION}_build/ghidra_${GHIDRA_VERSION}_PUBLIC_${GHIDRA_DATE}.zip

RUN curl -fsSL -o /tmp/ghidra.zip ${GHIDRA_URL} \
    && echo "$GHIDRA_SHA  /tmp/ghidra.zip" | sha256sum -c - \
    && unzip -q /tmp/ghidra.zip \
    && mv ghidra_${VERSION} /ghidra \
    && chmod +x /ghidra/ghidraRun \
    && echo "===> Remove prebuilt glibc natives so they are rebuilt for musl..." \
    && find /ghidra -type d -path "*/os/linux_*" -prune -exec rm -rf {} + \
    && echo "===> Clean up unnecessary files..." \
    && rm -rf /tmp/* /var/tmp/* /ghidra/docs /ghidra/Extensions/Eclipse /ghidra/licenses

WORKDIR /ghidra/support/gradle/

RUN gradle buildNatives

##########################################################################################
FROM alpine:3.23

# libstdc++/libgcc: the natively built decompiler is dynamically linked against them;
# without them `decompile` cannot start and Ghidra hangs on every decompilation
RUN apk add --no-cache openjdk25-jre bash libstdc++ libgcc fontconfig font-dejavu libxrender libxtst libxi libxext libx11 libxrandr
RUN apk add --no-cache -t .build-deps ca-certificates

COPY --from=builder /ghidra /ghidra
RUN chmod +x /ghidra/ghidraRun \
    && echo "===> Clean up unnecessary files..." \
    && rm -rf /var/lib/apt/lists/* /var/cache/apt/archives /tmp/* /var/tmp/* \
    && rm -rf /ghidra/docs \
    && rm -rf /ghidra/licenses \
    && rm -rf /ghidra/Extensions/Ghidra \
    && rm -rf /ghidra/Extensions/Eclipse \
    && find /ghidra -type f -name "*src*.zip" -exec rm -f {} \; \
    && apk del --purge .build-deps

WORKDIR /ghidra

COPY entrypoint.sh /entrypoint.sh
COPY server.conf /ghidra/server/server.conf

EXPOSE 13100 13101 13102
RUN mkdir /repos
ENTRYPOINT ["/entrypoint.sh"]
CMD [ "client" ]
