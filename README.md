<p align="center">
  <a href="https://github.com/blacktop/docker-ghidra"><img alt="Malice Logo" src="https://raw.githubusercontent.com/blacktop/docker-ghidra/master/ghidra.png" height="140" /></a>
  <a href="https://github.com/blacktop/docker-ghidra"><h3 align="center">docker-ghidra</h3></a>
  <p align="center">Ghidra Client/Server Docker Image</p>
  <p align="center">
    <a href="https://hub.docker.com/r/blacktop/ghidra/" alt="Docker Stars">
          <img src="https://img.shields.io/docker/stars/blacktop/ghidra.svg" /></a>
    <a href="https://hub.docker.com/r/blacktop/ghidra/" alt="Docker Pulls">
          <img src="https://img.shields.io/docker/pulls/blacktop/ghidra.svg" /></a>
    <a href="https://hub.docker.com/r/blacktop/ghidra/" alt="Docker Image">
          <img src="https://img.shields.io/badge/docker%20image-1.45GB-blue.svg" /></a>
    <a href="https://github.com/blacktop/docker-ghidra/actions/workflows/docker-image.yml" alt="Docker CI">
          <img src="https://github.com/blacktop/docker-ghidra/actions/workflows/docker-image.yml/badge.svg" /></a>
</p>

## Why?

Cuz installing Java on your Mac is gross. :smirk:

## Dependencies

- [eclipse-temurin](https://hub.docker.com/_/eclipse-temurin)

## Image Tags

```bash
REPOSITORY               TAG                 SIZE
blacktop/ghidra          latest              1.45GB
blacktop/ghidra          10                  1.45GB
blacktop/ghidra          10-beta             1.4GB
blacktop/ghidra          9.2                 1.33GB
blacktop/ghidra          9.1                 1.18GB
blacktop/ghidra          9.0                 1.18GB
```

> **NOTE:** tag `beta` is built from `master`

The `alpine` tag is built on musl: its native binaries are compiled on Alpine, not taken from the glibc builds in the Ghidra release.
The runtime image includes `libstdc++` and `libgcc`, which the natively built decompiler needs.

## Building

```bash
$ make build          # Debian-based image (directory named in LATEST)
$ make build-alpine   # Alpine-based image
```

The Ghidra release to download is set by three build arguments (`12/` and `alpine/` only).
If you don't set them, the defaults in the Dockerfile are used.

| Variable         | Meaning                                                   | Example                |
| ---------------- | --------------------------------------------------------- | ---------------------- |
| `GHIDRA_VERSION` | Ghidra version (the release tag `Ghidra_<version>_build`) | `12.2`                 |
| `GHIDRA_DATE`    | Build date in the release zip name                        | `20261016`             |
| `GHIDRA_SHA`     | SHA-256 of the release zip                                | `2c2cd776…`            |

```bash
$ make build GHIDRA_VERSION=12.3 GHIDRA_DATE=20270101 GHIDRA_SHA=<sha256>
# or directly
$ docker build --build-arg GHIDRA_VERSION=12.3 \
               --build-arg GHIDRA_DATE=20270101 \
               --build-arg GHIDRA_SHA=<sha256> 12
```

The date and SHA-256 are on the Ghidra [releases page](https://github.com/NationalSecurityAgency/ghidra/releases). The image tag still comes from the `LATEST` file, so a custom version is tagged like the default one.

## Getting Started

### Client

#### On Linux (Ubuntu)

The client talks to your local X server through the X11 unix socket.

1. Allow local containers to use your X server: `xhost +local:`
2. Start up Ghidra (latest version, currently 12.2)

```bash
$ docker run --init -it --rm \
             --name ghidra \
             --cpus 2 \
             --memory 4g \
             -e MAXMEM=4G \
             -e DISPLAY=$DISPLAY \
             -v /tmp/.X11-unix:/tmp/.X11-unix \
             -v /path/to/samples:/samples \
             -v /path/to/projects:/root \
             blacktop/ghidra:latest
```

Use `blacktop/ghidra:12.2` to pin the version, or `blacktop/ghidra:alpine` for the Alpine image.

3. When done, revoke access: `xhost -local:`

> **NOTE:** `xhost +local:` lets any local user connect to your X server. Revoke it when finished.

### Server

```bash
$ docker run --init -it --rm \
             --name ghidra-server \
             --cpus 2 \
             --memory 500m \
             -e MAXMEM=500M \           
             -e GHIDRA_USERS="root blacktop" \
             -v /path/to/repos:/repos \
             blacktop/ghidra server
```

### Headless

```bash
$ docker run --init -it --rm \
             --name ghidra-headless \
             --cpus 2 \
             --memory 4g \
             -e MAXMEM=4G \
             -v `pwd`:/samples \
             --link ghidra-server \
             blacktop/ghidra:beta support/analyzeHeadless ghidra://ghidra-server:13100/Apple/12.4.1/ -import /samples/dyld_shared_cache -connect blacktop -p -commit "Loading Dyld."
```

> **Note**
> To run just the server _(and connect from other GUI clients etc)_ you must expose the ports

```bash
$ docker run --init -it --rm \
             --name ghidra-server \
             --cpus 2 \
             --memory 500m \
             -p 13100:13100 \
             -p 13101:13101 \
             -p 13102:13102 \
             -e MAXMEM=500M \
             -e GHIDRA_USERS="root blacktop" \
             -v /path/to/repos:/repos \
             blacktop/ghidra server
```

#### Server keystore (Ghidra 12.2+)

As of Ghidra 12.2 a server **without a keystore only listens on the loopback interface**, so it is
unreachable from outside the container and `GHIDRA_IP` is ignored. Mount a PKCS#12 keystore and
point the server at it:

| variable                   | description                                                    |
| -------------------------- | -------------------------------------------------------------- |
| `GHIDRA_KEYSTORE`          | path of the server key/certificate keystore inside the container |
| `GHIDRA_KEYSTORE_PASSWORD` | password for that keystore                                     |
| `GHIDRA_IP`                | hostname/IP clients use to reach the server; must be in the certificate |

```bash
$ docker run --init -it --rm \
             --name ghidra-server \
             -p 13100:13100 \
             -p 13101:13101 \
             -p 13102:13102 \
             -e GHIDRA_USERS="root blacktop" \
             -e GHIDRA_IP=ghidra.example.com \
             -e GHIDRA_KEYSTORE=/keys/server.p12 \
             -e GHIDRA_KEYSTORE_PASSWORD=changeme \
             -v /path/to/keys:/keys:ro \
             -v /path/to/repos:/repos \
             blacktop/ghidra server
```

For a closed network you can generate a self-signed keystore with the bundled `certTool`
(it prompts for the certificate details); clients then have to trust the resulting certificate,
see `server/svrREADME.md` in the Ghidra install:

```bash
$ docker run --init -it --rm -v /path/to/keys:/keys --entrypoint /ghidra/server/certTool \
             blacktop/ghidra pkcs12 -self-signed -out /keys/server
```

`certTool` writes `server.p12` readable by root only. If you run the server container as another
user (`--user`), `chown` the keystore to that user and keep its mode at `0400`.

## TODO

- [ ] Figure out how to add `--network none` :wink:
- [ ] Figure out how to add `--read-only`

## Issues

Find a bug? Want more features? Find something missing in the documentation? Let me know! Please don't hesitate to [file an issue](https://github.com/blacktop/docker-ghidra/issues/new)

## Credits

- NSA Research Directorate [https://github.com/NationalSecurityAgency/ghidra](https://github.com/NationalSecurityAgency/ghidra)

> [!NOTE]  
> Ghidra added support for building Docker containers in **v11.4** [docker/README.md](https://github.com/NationalSecurityAgency/ghidra/blob/Ghidra_11.4_build/docker/README.md)

### License

Apache License (Version 2.0)
