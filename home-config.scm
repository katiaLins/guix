;; home-config.scm -- Home environment for user "ka"
;; Gerencia dotfiles (Sway, Fish) declarativamente.
;;
;;   guix home reconfigure /caminho/para/home-config.scm

(use-modules (gnu home)
             (gnu home services shells)
             (gnu home services sway)
             (gnu packages)
             (gnu packages wm)
             (gnu packages terminals)
             (gnu packages shells)
             (gnu packages fontutils)
             (gnu packages image)
             (gnu packages mpd)
             (gnu packages version-control)
             (gnu packages admin)
             (gnu packages bash)
             (gnu packages fonts)
             (gnu packages gnome)
             (gnu packages linux)
             (guix gexp))

(define my-sway-config
  (sway-configuration
    (variables
      `((mod . "Mod4")
        (left . "h")
        (down . "j")
        (up . "k")
        (right . "l")
        (term . ,(file-append foot "/bin/foot"))
        (menu . "fuzzel")))
    (keybindings
      `(($mod+Return       . "exec $term")
        ($mod+Shift+q      . "kill")
        ($mod+d            . "exec $menu")
        ($mod+t            . "exec $term")
        ($mod+e            . "exec thunar")
        ($mod+w            . "exec firefox")
        ($mod+Shift+c      . "reload")
        ($mod+Shift+e      . "exec swaynag -t warning -m 'Exit sway?' -B 'Yes' 'swaymsg exit'")
        ($mod+p            . "exec $HOME/.config/waybar/scripts/powermenu.sh")
        ($mod+s            . "exec foot -e $HOME/.config/waybar/scripts/toggle-ssd.sh")
        ($mod+n            . "exec nm-connection-editor")
        ($mod+$left        . "focus left")
        ($mod+$down        . "focus down")
        ($mod+$up          . "focus up")
        ($mod+$right       . "focus right")
        ($mod+Shift+$left  . "move left")
        ($mod+Shift+$down  . "move down")
        ($mod+Shift+$up    . "move up")
        ($mod+Shift+$right . "move right")
        ,@(map (lambda (i)
                 (cons (string-append "$mod+" (number->string i))
                       (string-append "workspace number "
                                      (number->string i))))
               (iota 10 1))
        ($mod+b            . "splith")
        ($mod+v            . "splitv")
        ($mod+f            . "fullscreen")
        ($mod+Shift+space  . "floating toggle")
        ($mod+space        . "focus mode_toggle")
        ($mod+r            . "mode resize")
        ($mod+minus        . "scratchpad show")
        ($mod+Shift+minus  . "move scratchpad")
        (XF86AudioMute         . "exec pactl set-sink-mute @DEFAULT_SINK@ toggle")
        (XF86AudioLowerVolume  . "exec pactl set-sink-volume @DEFAULT_SINK@ -5%")
        (XF86AudioRaiseVolume  . "exec pactl set-sink-volume @DEFAULT_SINK@ +5%")
        (XF86AudioMicMute      . "exec pactl set-source-mute @DEFAULT_SOURCE@ toggle")
        (XF86AudioPlay         . "exec playerctl play-pause")
        (XF86AudioPrev         . "exec playerctl previous")
        (XF86AudioNext         . "exec playerctl next")
        (XF86MonBrightnessDown . "exec brightnessctl set 5%-")
        (XF86MonBrightnessUp   . "exec brightnessctl set 5%+")
        (Print                 . "exec grim")))
    (modes
      `(("resize"
         ,@(map (lambda (key direction)
                  (cons key
                        (string-append "resize " direction " 10px")))
                '("h" "j" "k" "l" "Left" "Down" "Up" "Right")
                '("shrink width" "grow height"
                  "shrink height" "grow width"
                  "shrink width" "grow height"
                  "shrink height" "grow width"))
         (Return . "mode default")
         (Escape . "mode default"))))
    (inputs
      (list (sway-input
              (identifier "type:keyboard")
              (config `((xkb_layout "br")
                        (xkb_model "thinkpad"))))))
    (outputs
      (list (sway-output
              (identifier "eDP-1")
              (background ,(file-append swaybg
                                        "/share/backgrounds/sway/"
                                        "Sway_Wallpaper_Blue_1920x1080.png")))))
    (startup-programs
      (list "mako"
            "pipewire"
            "pipewire-pulse"
            "wireplumber"
            "blueman-applet"
            #~(string-append
               "env GDK_BACKEND=wayland DISPLAY='' nm-applet")
            #~(string-append
               "env GDK_BACKEND=wayland DISPLAY='' "
               #$(file-append polkit-gnome
                              "/lib/polkit-gnome/"
                              "polkit-gnome-authentication-agent-1"))))
    (startup+reload-programs
      (list "waybar"
            "$HOME/.config/sway/brightness-persist.sh"
            "$HOME/.config/sway/lid-handler.sh"))
    (extra-content
      '("default_border none"))
    (bar
      (sway-bar
        (status_command "waybar")
        (position "top")
        (height 28)
        (colors
          (sway-bar-colors
            (background "#1e222a")
            (statusline "#adb1b9")
            (focused_workspace "#6a6577" "#6a6577" "#c8ccd4")
            (inactive_workspace "#1e222a" "#1e222a" "#555555")
            (urgent_workspace "#e06c75" "#e06c75" "#ffffff")))))))

(home-environment
  (packages (list foot fuzzel mako waybar
                  font-dejavu font-jetbrains-mono
                  brightnessctl grim slurp playerctl
                  git bash polkit-gnome))
  (services
    (list
      (service home-sway-service-type my-sway-config)
      (service home-fish-service-type
               (home-fish-configuration
                 (config
                   '((if status is-interactive
                        (sysinfo))
                     (if status is-login
                         (if (and (not (getenv "DISPLAY"))
                                  (not (getenv "WAYLAND_DISPLAY"))
                                  (string= (tty) "/dev/tty1"))
                             (exec "sway")))))
                 (aliases
                   '(("ll" . "eza -l --icons --git --group-directories-first")
                     ("ls" . "eza --icons --git --group-directories-first")
                     ("cat" . "bat --paging=never")
                     ("up" . "sudo guix pull && sudo guix system reconfigure /etc/config.scm && guix home reconfigure $HOME/.guix-home/config.scm")
                     ("limp" . "guix gc && rm -rf ~/.cache/*")))
                 (functions
                   '((sysinfo .
                      ,(plain-file "sysinfo.fish"
                        "function sysinfo
  set c_green (set_color 0d597f --bold)
  set c_reset (set_color normal)
  set c_white (set_color white --bold)
  echo \" \"
  echo \"  \"$c_green\"\\uf300 \"$c_white(whoami)\"@\"(hostname)
  echo \"  \"$c_green\"----------------\"
  echo \"  \"$c_green\" \\uf303 OS:     \"$c_reset\"GNU Guix\"
  echo \"  \"$c_green\" \\ue73f Kernel:  \"$c_reset(uname -r)
  echo \"  \"$c_green\" \\uf017 Uptime:  \"$c_reset(uptime | sed 's/.*up //' | sed 's/,.*//' | string trim)
  echo \"  \"$c_green\" \\uf15c Pkgs:    \"$c_reset(count /gnu/store/*-*)
  echo \"  \"$c_green\" \\ueaaf Shell:   \"$c_reset\"Fish\"
  echo \"  \"$c_green\" \\uf343 WM:      \"$c_reset\"Sway\"
  echo \"  \"$c_green\" \\uf2db CPU:     \"$c_reset(grep 'model name' /proc/cpuinfo | head -1 | cut -d: -f2 | string trim | sed 's/(R)//g;s/(TM)//g')\"
  echo \"  \"$c_green\" \\uf0e4 Mem:     \"$c_reset(free -h | grep Mem | awk '{print $3 \"/\" $2}')\"
  echo \" \"
end")))))))))
