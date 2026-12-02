# pnpm pinned to the version in mise.toml and apps/package.json
# ("packageManager"). nixpkgs dropped pnpm_9 after its EOL, and the default
# pnpm is a newer major, so the npm release tarball is packaged directly.
{ lib, stdenvNoCC, fetchurl, makeWrapper, nodejs }:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "pnpm";
  version = "9.15.9";

  src = fetchurl {
    url =
      "https://registry.npmjs.org/pnpm/-/pnpm-${finalAttrs.version}.tgz";
    hash = "sha256-z4anrXZEBjldQoam0J1zBxFyCsxtk+nc6ax6xNxKKKc=";
  };

  nativeBuildInputs = [ makeWrapper ];

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec/pnpm $out/bin
    cp -r . $out/libexec/pnpm
    makeWrapper ${lib.getExe nodejs} $out/bin/pnpm \
      --add-flags $out/libexec/pnpm/bin/pnpm.cjs
    makeWrapper ${lib.getExe nodejs} $out/bin/pnpx \
      --add-flags $out/libexec/pnpm/bin/pnpx.cjs
    runHook postInstall
  '';

  meta = {
    description = "Fast, disk space efficient package manager";
    homepage = "https://pnpm.io";
    license = lib.licenses.mit;
    mainProgram = "pnpm";
  };
})
