{ inputs, ... }:
{
  flake.modules.nixos.gui =
    { pkgs, ... }:
    let
      sp = inputs.self.packages.${pkgs.stdenv.hostPlatform.system};
    in
    {
      environment.systemPackages = with pkgs; [
        geetree
        # image-combine
        # slimdeer
        piclite
        portop
        lsd-today
        anything
        # spor
        # zfiletimemachine
        ratclone
        # rwx
        # rox
        sonora
        # neiro
        bearwave
        # rustle
        # yesplaymusic
        pigma
        mygo-music
        milkfrog-music
        # fusion
        # agent-one
        bowel
        # zen-notes
        mareader
        # breeze
        # venerax
        sshyard
        # ghost-downloader
        # pixora-icons

        # [ wrapper ]
        sp.wrapper-emacs
        # sp.wrapper-alacritty
        sp.wrapper-cava
        sp.wrapper-foot
        sp.wrapper-ghostty
        # sp.wrapper-helix
        sp.wrapper-kitty
        sp.wrapper-mpv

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
        # https://github.com/nix-community/home-manager/issues/5173
        # (lib.hiPrio localsend)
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
        helixnotes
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
