let
  gitName = "zendo";
  gitEmail = "linzway@qq.com";
in
{
  flake.modules.nixos.git =
    { lib, pkgs, ... }:
    {
      programs.git = {
        enable = true;

        lfs.enable = true;

        config = {
          user = {
            name = gitName;
            email = gitEmail;
          };

          column.ui = "auto";
          init.defaultBranch = "main";

          core = {
            excludesfile = "/etc/gitignore";
            pager = lib.getExe pkgs.delta;
          };
          interactive.diffFilter = "${lib.getExe pkgs.delta} --color-only";
          credential.helper = lib.getExe pkgs.git-credential-oauth;

          # ── 大仓库 / monorepo 优化 ──
          # 索引：v4 + 跳过尾部 hash + 未跟踪目录缓存。5 万文件级别的仓库提速明显
          feature.manyFiles = true;
          index.version = 4;
          index.skipHash = true;
          core.untrackedCache = "keep";
          # 打包 / 抓取并行到所有核
          pack.threads = 0;
          fetch.parallel = 4;
          # 每次 fetch 增量追加 commit-graph，避免下次还要全量走图
          fetch.writeCommitGraph = true;
          gc.writeCommitGraph = true;
          # fetch 时顺手清掉远端已删除的分支
          fetch.prune = true;
          # nixpkgs 这类仓库天天 rebase：记住冲突解法，冲突展示成 3 栏
          rerere.enabled = true;
          merge.conflictStyle = "zdiff3";
          pull.rebase = true;
          rebase.autoStash = true;
          rebase.autoSquash = true;
          # 路径受限的 log / diff 走直方图算法更快
          diff.algorithm = "histogram";
          # 定时任务交给命令式：每个仓库跑一次 git maintenance start
          maintenance.strategy = "incremental";

          # safe.directory = [
          #   "~/nsworld"
          #   "~/Projects/nixpkgs"
          # ];

          alias = {
            st = "status -sb";
            ds = "diff --stat";
            unstage = "reset HEAD --";
            undo = "reset --hard HEAD~1";
            patch = "format-patch --stdout HEAD~1";
            rpatch = "reset --hard HEAD~1";
            rank = "shortlog -s -n --no-merges";
            ls = "log --stat --abbrev-commit";
            lg = "log --graph --decorate --all --oneline";
            ll = "log --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr %an)%Creset' --abbrev-commit --date=relative";
            pr-pull = "!f() { git fetch upstream pull/$1/head:pr-$2-$1 && git checkout pr-$2-$1; }; f";
          };
        };
      };

      environment.etc.gitignore.text = ''
        .csvignore
        .DS_Store
        .vscode
        .agent-shell
        .sentry-native
        *.drv
        *.qcow2
        result
        result-*
        .direnv
        .envrc
        *.py?
        __pycache__/
        .venv/
      '';
    };
}
