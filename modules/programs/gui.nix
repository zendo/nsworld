{
  flake.modules.nixos.gui =
    { pkgs, ... }:
    {
      environment.systemPackages = with pkgs; [
        regenschirm
        # kiwi-weather
        # nsh
        geetree
        piclite
        lighter
        portop
        motty
        winc
        # spor
        # zfiletimemachine
        ratclone
        fsend
        # neiro
        maia
        rox
        # sonora
        gravify
        # rustify
        milkfrog-music
        myplayergo
        # zen-notes
        # mareader
        # breeze
        # venerax
        # pixora-icons
        krss
        # (helium.override { withWidevine = true; })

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
        ffmpeg # 1.94 MiB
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
        # ciano

        # [ Image Manipulation ]
        imagemagick
        # shutter
        # pinta
        # contrast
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
        poppler-utils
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
        # kmon # kernel modules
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
