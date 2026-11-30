if status is-interactive
    # Starship custom prompt
    starship init fish | source

    # Direnv + Zoxide
    command -v direnv &> /dev/null && direnv hook fish | source
    # fish 4.9 ships its functions COMPILED IN, so $__fish_data_dir/functions/cd.fish does not
    # exist; zoxide's fish init sources exactly that path and warns twice on every shell.
    # Copy the real cd function to the name zoxide looks for, so it skips the file.
    functions -q __zoxide_cd_internal; or functions -c cd __zoxide_cd_internal
    command -v zoxide &> /dev/null && zoxide init fish --cmd z | source

    # Better ls
    alias ls='eza --icons --group-directories-first -1'
    alias zed='zeditor'
   
    # Abbrs
    abbr lg 'lazygit'
    abbr gd 'git diff'
    abbr ga 'git add .'
    abbr gc 'git commit -am'
    abbr gl 'git log'
    abbr gs 'git status'
    abbr gst 'git stash'
    abbr gsp 'git stash pop'
    abbr gp 'git push'
    abbr gpl 'git pull'
    abbr gsw 'git switch'
    abbr gsm 'git switch main'
    abbr gb 'git branch'
    abbr gbd 'git branch -d'
    abbr gco 'git checkout'
    abbr gsh 'git show'

    abbr l 'ls'
    abbr ll 'ls -l'
    abbr la 'ls -a'
    abbr lla 'ls -la'

    # For jumping between prompts in foot terminal
    function mark_prompt_start --on-event fish_prompt
        echo -en "\e]133;A\e\\"
    end

    # Run bash snippets without leaving fish
    function doh
        bash -c "$argv"
    end
    
end
