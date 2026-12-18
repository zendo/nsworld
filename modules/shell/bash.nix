{
  flake.modules.nixos.bash =
    { modulesPath, pkgs, ... }:
    let
      inklingCfg = ''
        eval "$(${pkgs.inkling}/bin/inkling init bash)"
      '';

      bashAutosuggestionsCfg = ''
        # Alt-F 按词接受；兼容常见的 Alt-Right / Ctrl-Right
        BASH_AUTOSUGGEST_PARTIAL_ACCEPT_KEYSEQS='\ef \e[1;3C \e[1;5C'
        source ${pkgs.bash-autosuggestions}/lib/bash-autosuggestions/bash-autosuggestions.bash
      '';

      # flyline and blesh do not need it.
      completeAliasCfg = ''
        source ${pkgs.complete-alias}/bin/complete_alias
        # Aliases are defined after this snippet, so register them at the first prompt.
        _complete_alias_register() {
          [[ -n ''${__complete_alias_done-} ]] && return
          __complete_alias_done=1
          ((''${#BASH_ALIASES[@]})) && complete -F _complete_alias "''${!BASH_ALIASES[@]}"
          return 0
        }
        PROMPT_COMMAND="_complete_alias_register''${PROMPT_COMMAND:+;$PROMPT_COMMAND}"
      '';

      flylineCfg = ''
        # Flyline Setup
        enable -f ${pkgs.flyline}/lib/libflyline.so flyline
        # flyline suggestions --auto-suggest false
        flyline mouse --mode disabled
        # flyline key bind Right inlineSuggestionAvailable+cursorAtEnd+!tabCompletionMultiColAvailable=inlineSuggestionAcceptOneWord
        flyline key bind Ctrl+f inlineSuggestionAvailable+cursorAtEnd+!tabCompletionMultiColAvailable=inlineSuggestionAccept

        # Agent mode
        flyline set-agent-mode \
          --system-prompt "Be concise. Answer ONLY with a raw JSON array of at most 3 items with objects containing: command and description. Do not wrap in markdown code blocks. Command will be a Bash command." \
          --trigger-prefix ': ' \
          --command 'pi --mode text'
      '';

      bleshCfg = ''
        source ${pkgs.blesh}/share/blesh/ble.sh

        bleopt color_scheme=rosepine_moon
        bleopt prompt_eol_mark=' '

        # Enable alias command completion
        shopt -s progcomp_alias

        # ble.sh binds these to copy-backward-sword; restore readline's
        # backward-kill-word (Alt+Backspace / Alt+Ctrl+H)
        ble-bind -f 'M-C-?' kill-backward-cword # Alt+Backspace (ESC DEL)
        ble-bind -f 'M-DEL' kill-backward-cword # Alt+Backspace (DEL)
        ble-bind -f 'M-BS'  kill-backward-cword # Alt+Backspace (ESC BS)
        ble-bind -f 'M-C-h' kill-backward-cword # Alt+Ctrl+H (ESC Ctrl+H)

        # Right inserts one word of the auto-complete suggestion (like Tab),
        # instead of the whole suggested command.
        # Use insert-cword instead of insert-word for finer word boundaries.
        # ble-bind -m auto_complete -f right 'auto_complete/@end insert-word'
      '';
    in
    {
      programs.bash.interactiveShellInit = ''
        ${bashAutosuggestionsCfg}
        ${completeAliasCfg}

        # Functions
        nix-build-ls() {
          nix build --print-out-paths --no-link "nixpkgs#$1" | xargs yazi
        }
      '';

      # Only work on Vanilla Bash
      environment.etc.inputrc.text = ''
        ${builtins.readFile "${modulesPath}/programs/bash/inputrc"}
        set bind-tty-special-chars on
        set blink-matching-paren on
        set colored-completion-prefix on
        set colored-stats on
        set completion-ignore-case on
        set enable-bracketed-paste on
        set mark-symlinked-directories on
        set match-hidden-files on
        set show-all-if-ambiguous on
        "\C-h": backward-kill-word
      '';
    };
}
