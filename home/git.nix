# Identity comes from the host's user.nix via osConfig (the system config).
{ osConfig, ... }:

{
  programs.git = {
    enable = true;

    # All git config now goes under settings
    settings = {
      user = {
        name = osConfig.user.fullName;
        email = osConfig.user.email;
      };

      core.editor = "nvim";
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      diff.colorMoved = "default";
      merge.conflictStyle = "diff3";
      rerere.enabled = true;

      # Git aliases for common operations
      alias = {
        # Pretty log formats
        lg = "log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit";
        lga = "log --color --graph --pretty=format:'%Cred%h%Creset -%C(yellow)%d%Creset %s %Cgreen(%cr) %C(bold blue)<%an>%Creset' --abbrev-commit --all";
        ll = "log --pretty=format:'%C(yellow)%h%Cred%d\\ %Creset%s%Cblue\\ [%cn]' --decorate --numstat";

        # Short status
        st = "status -s";

        # Common operations
        co = "checkout";
        br = "branch";
        ci = "commit";
        ca = "commit -a";
        cm = "commit -m";
        cam = "commit -am";

        # Diff shortcuts
        df = "diff";
        dc = "diff --cached";

        # Reset shortcuts
        unstage = "reset HEAD --";
        last = "log -1 HEAD";

        # Show what happened
        visual = "!gitk";

        # Stash shortcuts
        sl = "stash list";
        sa = "stash apply";
        ss = "stash save";
      };
    };
  };
}