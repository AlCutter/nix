{
  lib,
  stdenv,
  fetchFromGitHub,
  autoreconfHook,
  libtool,
  pkg-config,
  pipewire,
}:

# PipeWire module providing xrdp audio redirection: it creates an
# "xrdp-sink" and "xrdp-source" inside the user's PipeWire graph, fed by the
# RDP client's audio channels (the PipeWire equivalent of
# pulseaudio-module-xrdp, which does not work with pipewire-pulse).
#
# The module is loaded at RDP session start by load_pw_modules.sh (installed
# to $out/libexec), which needs PIPEWIRE_MODULE_DIR pointing at this package's
# module directory, since it lives outside PipeWire's own module dir.
stdenv.mkDerivation (finalAttrs: {
  pname = "pipewire-module-xrdp";
  version = "0.2";

  src = fetchFromGitHub {
    owner = "neutrinolabs";
    repo = "pipewire-module-xrdp";
    rev = "v${finalAttrs.version}";
    hash = "sha256-7UspJxpxFy/W15Hz4mtLCIxx42t+vpnRxNJk67BmWJk=";
  };

  nativeBuildInputs = [
    autoreconfHook
    libtool
    pkg-config
  ];

  buildInputs = [ pipewire ];

  # Upstream's configure derives the prefix from the `pw` binary (which would
  # resolve to PipeWire's store path) and the module dir from pkg-config.
  # Keep all install locations inside $out.
  configureFlags = [
    "--prefix=${placeholder "out"}"
    "--with-module-dir=${placeholder "out"}/lib/pipewire-0.3"
    "--with-xdgautostart-dir=${placeholder "out"}/etc/xdg/autostart"
  ];

  meta = with lib; {
    description = "PipeWire module for xrdp sound redirection (virtual sink/source)";
    homepage = "https://github.com/neutrinolabs/pipewire-module-xrdp";
    license = licenses.mit;
    platforms = platforms.linux;
    maintainers = [ ];
  };
})