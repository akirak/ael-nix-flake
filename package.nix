{
  lib,
  stdenv,
  aws-lc,
  bun,
  nodejs_26,
  pkg-config,
  rustPackages_1_100,
  src,
  writableTmpDirAsHomeHook,
  zstd,
  version,
}:
let
  pname = "ael";

  bunDeps = stdenv.mkDerivation {
    pname = "${pname}-bun-deps";
    inherit version src;

    strictDeps = true;
    __structuredAttrs = true;

    impureEnvVars = lib.fetchers.proxyImpureEnvVars ++ [
      "GIT_PROXY_COMMAND"
      "SOCKS_SERVER"
    ];

    nativeBuildInputs = [
      bun
      writableTmpDirAsHomeHook
      zstd
    ];

    dontConfigure = true;
    dontFixup = true;

    buildPhase = ''
      runHook preBuild

      export BUN_INSTALL_CACHE_DIR="$(mktemp -d)/bun-cache"
      cd ui
      bun pm fetch --os='*' --cpu='*' --libc='*'
      find "$BUN_INSTALL_CACHE_DIR" -mindepth 2 -maxdepth 3 -type l -delete
      find "$BUN_INSTALL_CACHE_DIR" -mindepth 1 -maxdepth 2 -type d -empty -delete

      mkdir -p "$out"
      LC_ALL=C tar \
        --sort=name \
        --mtime="@$SOURCE_DATE_EPOCH" \
        --owner=0 --group=0 --numeric-owner \
        --pax-option=exthdr.name=%d/PaxHeaders/%f,delete=atime,delete=ctime \
        --zstd -cf "$out/bun-cache.tar.zst" \
        -C "$BUN_INSTALL_CACHE_DIR" .

      runHook postBuild
    '';

    outputHash = "sha256-mTBfGkTcsohf5RTgSSXnj20eNiNwHdFd8lq4IMfZgF0=";
    outputHashMode = "recursive";
  };
in
rustPackages_1_100.rustPlatform.buildRustPackage (finalAttrs: {
  inherit pname version src;

  strictDeps = true;
  __structuredAttrs = true;

  nativeBuildInputs = [
    bun
    nodejs_26
    pkg-config
    writableTmpDirAsHomeHook
    zstd
  ];
  buildInputs = [ aws-lc ];

  cargoHash = "sha256-wqRvoLGJZ+eBPj3reXNFfk547Idf4AMQSfIurq5By68=";
  cargoBuildFlags = [
    "--bin"
    "ael"
  ];
  doCheck = false;

  preBuild = ''
    export BUN_INSTALL_CACHE_DIR="$(mktemp -d)/bun-cache"
    mkdir -p "$BUN_INSTALL_CACHE_DIR"
    tar --zstd --no-same-owner \
      -xf "${bunDeps}/bun-cache.tar.zst" \
      -C "$BUN_INSTALL_CACHE_DIR"

    (
      cd ui
      bun install \
        --offline \
        --frozen-lockfile \
        --ignore-scripts \
        --no-progress
      patchShebangs node_modules
      bun run build
      test -s dist/index.html
    )
  '';

  meta = {
    description = "Machine-checked representation of a repository's intent, architecture, behavior, and reasoning";
    homepage = "https://github.com/0xff-ai/ael";
    license = lib.licenses.asl20;
    mainProgram = "ael";
    platforms = lib.platforms.linux ++ lib.platforms.darwin;
  };
})
