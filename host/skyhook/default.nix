# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ nixpkgs, inputs, config, lib, pkgs, ... }:
let
#  unstableTarball =
#    fetchTarball
#      https://github.com/NixOS/nixpkgs/archive/nixos-unstable.tar.gz;
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ../../module/sdr
    ];


  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  nix = {
    settings = {
      extra-experimental-features = [
      	"nix-command"
	"flakes"
      ];
      trusted-users = [ "al" ];
    };
  };

  # Optimize storage and automatic scheduled GC running
  # If you want to run GC manually, use commands:
  # `nix-store --optimize` for finding and eliminating redundant copies of identical store paths
  # `nix-store --gc` for optimizing the nix store and removing unreferenced and obsolete store paths
  # `nix-collect-garbage -d` for deleting old generations of user profiles
  nix.settings.auto-optimise-store = true;
  nix.optimise.automatic = true;
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };


  networking = {
    hostName = "skyhook";

    useDHCP = lib.mkDefault true;

    networkmanager = {
      enable = true; 
    };
  };

  time.timeZone = "Europe/London";

  # Select internationalisation properties.
  # i18n.defaultLocale = "en_US.UTF-8";
  # console = {
  #   font = "Lat2-Terminus16";
  #   keyMap = "us";
  #   useXkbConfig = true; # use xkb.options in tty.
  # };

  services.fwupd.enable = true;

  # Enable the GNOME Desktop Environment.
  # services.xserver.displayManager.gdm.enable = true;
  # services.xserver.desktopManager.gnome.enable = true;
  

  # Configure keymap in X11
  # services.xserver.xkb.layout = "us";
  # services.xserver.xkb.options = "eurosign:e,caps:escape";

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  # Enable sound.
  # services.pulseaudio.enable = true;
  # OR
  # services.pipewire = {
  #   enable = true;
  #   pulse.enable = true;
  # };

  # currently broken
  # services.openwebrx.enable = true;

  # Enable touchpad support (enabled default in most desktopManager).

  users.users.al = {
    isNormalUser = true;
    extraGroups = [ "wheel" "video" "dialout" "networkmanager" "docker" "audio" ];
     packages = with pkgs; [
     ];
     shell = pkgs.zsh;
     # Headless host: sessions only arrive via RDP, which does not start a
     # full systemd user login on its own. Linger keeps user@1000 (and thus
     # /run/user/1000 plus the PipeWire sockets) available from boot, so the
     # xrdp audio loader can always reach the user's PipeWire graph.
     linger = true;
  };

  programs = {
    neovim = {
      enable = true;
      defaultEditor = true;
      viAlias = true;
      vimAlias = true;
      withRuby = false;
      withPython3 = true;
    };

    direnv.enable = true;
    dconf.enable = true;
    ssh.startAgent = true;
    
    zsh = {
      enable = true;
      ohMyZsh = {
        enable = true;
      };
    };

    # For running dynamically linked binaries
    nix-ld.enable = true;
    nix-ld.libraries = with pkgs; [
      # Add missing libraries here, e.g.:
      # stdenv.cc.cc
      # openssl
      # glib

      # For OGP_G100_Tool (export limit device for battery)
      libxcb
      libz
    ];
  };
    
  fonts.packages = with pkgs; [
   liberation_ttf
   nerd-fonts.envy-code-r
   roboto-mono
   font-awesome
  ];

  environment.enableAllTerminfo = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
    usbutils

    alacritty
    btop
    coreutils
    curl
    file
    fuzzel
    fzf
    git
    killall
    lsof
    nix-search
    oh-my-zsh
    picocom
    starship
    tmux
    wget
    neovim

    # CLI tools used by the xrdp audio session loader: pw-cli/pw-metadata
    # (pipewire) and pactl (pulseaudio). PulseAudio is *not* the sound
    # server here -- only its command line tools are used.
    pipewire
    pulseaudio
  ];

  nixpkgs.config = {
    allowUnfree = true;
    packageOverrides = pkgs: with pkgs; {
      unstable = import unstableTarball {
        config = config.nixpkgs.config;
      };
    };
  };


  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;

  services = {
    devmon.enable = true;
    gvfs.enable = true;
    udisks2.enable = true;
    dbus.enable = true;

    # The XFCE module enables gnome-keyring by default, which drags in
    # gcr-ssh-agent; that conflicts with programs.ssh.startAgent, which this
    # host uses, so keep the GCR agent off.
    gnome.gcr-ssh-agent.enable = false;

    # XFCE desktop, used for RDP sessions (see xrdp below). No display
    # manager is enabled -- sessions come in via xrdp, not a local greeter.
    xserver = {
      enable = true;
      desktopManager.xfce.enable = true;
    };

    # Headless RDP access. xrdp bundles its own xorgxrdp backend, so this
    # works without a local X server running. Sessions run XFCE.
    #
    # Audio uses neutrinolabs' pipewire-module-xrdp: at session start,
    # load_pw_modules.sh creates xrdp-sink/xrdp-source nodes in the user's
    # PipeWire graph (fed by the RDP client's audio channels) and makes them
    # the defaults, so sound plays on / is captured from the remote client.
    # The existing PipeWire virtual devices (see module/sdr) are untouched.
    xrdp = {
      enable = true;
      openFirewall = true;
      defaultWindowManager =
        let
          pipewire-module-xrdp = pkgs.callPackage ../../pkgs/pipewire-module-xrdp/package.nix { };
        in
        # NOTE: this option is typed `str`, so it must be a script string,
        # not a derivation; startwm.sh executes it directly.
        ''
          # xrdp-sesman wipes the session environment and only re-adds a few
          # variables plus whatever PAM exported. XDG_RUNTIME_DIR is only
          # present when pam_systemd managed to validate /run/user/$UID during
          # session setup -- on a fresh RDP-only login that races with the
          # startup of user@.service. Without it, pw-cli/pactl cannot find the
          # user's PipeWire graph, load_pw_modules.sh exits silently, and no
          # xrdp-sink/xrdp-source nodes are ever created.
          export XDG_RUNTIME_DIR="/run/user/\$(id -u)"
          # The module lives outside PipeWire's own module directory, so tell
          # the loader where to find libpipewire-module-xrdp.so.
          export PIPEWIRE_MODULE_DIR="${pipewire-module-xrdp}/lib/pipewire-0.3"
          # sesman logs to /dev/null, so keep the loader's output somewhere
          # visible; failures are otherwise completely silent.
          ${pipewire-module-xrdp}/libexec/pipewire-module-xrdp/load_pw_modules.sh >>/tmp/xrdp-pipewire-load.log 2>&1 || true
          exec ${pkgs.xfce4-session}/bin/startxfce4
        '';
    };
  };

  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  networking.firewall.enable = false;
  system.stateVersion = "26.11";
}

