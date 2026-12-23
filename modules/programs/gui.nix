{
  flake.modules.nixos.gui =
    { pkgs, ... }:
    {
      # Nimbra's bundled WPE WebKit starts its sandbox at the absolute paths it was built
      # with; without them it falls back to its own reader and a plain-text editor.
      # systemd.tmpfiles.rules = [
      #   "L+ /usr/bin/bwrap - - - - ${pkgs.bubblewrap}/bin/bwrap"
      #   "L+ /usr/bin/xdg-dbus-proxy - - - - ${pkgs.xdg-dbus-proxy}/bin/xdg-dbus-proxy"
      # ];

      environment.systemPackages = with pkgs; [
        regenschirm
        kiwi-weather
        nsh
        geetree
        piclite
        lighter
        portop
        motty
        winc
        # spor
        # zfiletimemachine
        remote-sync-explorer
        ratclone
        rwx
        rox
        # sonora
        # neiro
        # yesplaymusic
        # pigma
        milkfrog-music
        # zen-notes
        mareader
        # breeze
        # venerax
        # ghost-downloader
        # pixora-icons
        # (helium.override { withWidevine = true; })
        # svp cache
        fusion
        krss

        # [ wrapper ]
        wrapper-emacs
        # wrapper-alacritty
        wrapper-cava
        wrapper-foot
        wrapper-ghostty
        # wrapper-helix
        wrapper-kitty
        wrapper-mpv

        # [ Social ]
        telegram-desktop # :webkitgtk
        # vesktop # discord
        # fractal
        # fluffychat
        # newsflash

        # [ Multimedia ]
        # mpd
        # rmpc
        # qmmp
        audacious
        # rhythmbox
        # cliamp
        # go-musicfox
        # splayer # :electron
        # qqmusic
        spotify
        # folia-major
        # feishin
        # mousai
        songrec
        kooha
        # jamesdsp
        # easyeffects
        # kazumi # anime
        # yt-dlp
        # vlc
        # ffmpeg
        # ciano

        # [ Image Manipulation ]
        # shutter
        # pinta
        contrast
        # gradia # huge size
        satty # annotation

        # remmina # :webkitgtk
        # localsend
        # qbittorrent
        qbittorrent-enhanced
        # deja-dup
        # vorta # borg backup

        # [ Reader ]
        # foliate # :webkitgtk
        # readest # :webkitgtk
        # koodo-reader
        # comigo
        # yacreader

        # [ OFFICE ]
        # (aerion.override { withOAuth = true; }) # :mail
        # bitwarden-desktop
        # keyguard
        # obsidian
        # helixnotes
        # joplin-desktop
        # libreoffice-fresh
        # drawio
        # rnote # handwritten note
        # planify
        meld
        # textpieces
        # devtoolbox
        # sublime-merge # fast for huge Monorepo
        # qalculate-gtk # scientific calculator

        # [ Terminal ]
        graphviz
        # imagemagick
        exiftool
        ffmpegthumbnailer
        # unar # free but oversize
        unrar # :unfree

        # [ HARDWARE TOOLS ]
        parted
        gptfdisk
        efibootmgr
        # efitools
        # amdgpu_top
        # nvtopPackages.amd
        inxi
        lm_sensors
        lshw
        kmon # kernel modules
        hwinfo
        # multiverse.versions.hwinfo."22.0"
        cpufetch
        usbutils
        nvme-rs
        dmidecode
        # glxinfo
        # libva-utils # vainfo
        # vulkan-tools
        pulseaudio # pactl list sink-inputs
        cpufrequtils
        pciutils
        edid-decode
        read-edid
        xeyes
        wl-clipboard
        # libinput
        android-tools
        # squirreldisk
        # mission-center

        # [ Games ]
        # pvzge
        mgba
        # ppsspp
        # melonds
        # desmume
      ];
    };
}
