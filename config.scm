;; config.scm -- Guix System Configuration for ThinkPad E14
;; Migration from Alpine Linux + Sway + Waybar
;; Uses nonguix for full Linux kernel (Intel WiFi/Bluetooth firmware)
;;
;; Hardware:
;;   - Lenovo ThinkPad E14 (20RB000QBR)
;;   - Intel Core i5-10210U (4C/8T) + UHD Graphics 620
;;   - 16GB RAM
;;   - NVMe: SanDisk SSD Plus 250GB (root + swap)
;;   - SATA: Kingston SA400S3 480GB (LUKS encrypted data)
;;   - Intel WiFi AC 9462 + Bluetooth
;;
;; Required setup:
;;   1. Boot from nonguix ISO
;;   2. Run graphical installer
;;   3. Before rebooting:
;;      cp channels.scm /mnt/etc/channels.scm
;;      cp config.scm /mnt/etc/config.scm
;;      guix time-machine -C /mnt/etc/channels.scm -- \
;;        system init /mnt/etc/config.scm /mnt

(use-modules (gnu)
             (gnu system nss)
             (nongnu packages linux)
             (nongnu packages firmware)
             (nongnu system linux-initrd))

(use-service-modules
  admin audio avahi base dbus desktop
  networking pm ssh xorg)

(use-package-modules
  admin audio certs compression fonts
  freedesktop glib gnome image mpd
  package-management pulseaudio shells
  terminals version-control video wm xdisorg xfce)

(operating-system

  ;; --- KERNEL (nonguix: full Linux, not Linux-libre) ---
  (kernel linux-lts)
  (initrd microcode-initrd)
  (firmware (list linux-firmware))

  ;; --- LOCALE / TIME / KEYBOARD ---
  (locale "pt_BR.utf8")
  (timezone "America/Sao_Paulo")
  (keyboard-layout (keyboard-layout "br" "thinkpad"))

  ;; --- BOOTLOADER ---
  (bootloader (bootloader-configuration
                (bootloader grub-efi-bootloader)
                (targets (list "/boot/efi"))
                (keyboard-layout keyboard-layout)))

  ;; --- FILESYSTEMS ---
  ;; nvme0n1p1: EFI (vfat, UUID=F0E7-0D84)
  ;; nvme0n1p3: root (ext4, UUID=5e43e5f8-447d-4d55-b2b0-e5e5086e4c99)
  ;; sda1: LUKS data disk (not auto-mounted, handled by user scripts)
  (file-systems (cons*
                  (file-system
                    (device (uuid "5e43e5f8-447d-4d55-b2b0-e5e5086e4c99"
                                  'ext4))
                    (mount-point "/")
                    (type "ext4"))
                  (file-system
                    (device (uuid "F0E7-0D84" 'fat))
                    (mount-point "/boot/efi")
                    (type "vfat"))
                  %base-file-systems))

  ;; --- SWAP ---
  ;; nvme0n1p2 (UUID=6df5e7f4-3538-49b0-94c7-417318e0ec6e)
  (swap-devices (list (swap-space
                        (target
                          (uuid "6df5e7f4-3538-49b0-94c7-417318e0ec6e")))))

  ;; --- HOSTNAME ---
  (host-name "thinkpad")

  ;; --- USERS ---
  (users (cons* (user-account
                  (name "ka")
                  (comment "ka")
                  (group "users")
                  (home-directory "/home/ka")
                  (shell (file-append fish "/bin/fish"))
                  (supplementary-groups
                    '("wheel" "netdev" "audio" "video"
                      "seat" "lp" "input" "kvm" "docker")))
                %base-user-accounts))

  (groups (cons* (user-group (name "ka"))
                 %base-groups))

  ;; --- SYSTEM-WIDE PACKAGES ---
  (packages (cons*
              ;; --- WM / Desktop ---
              ;; Sway 1.10+ (Wayland compositor)
              sway swaybg swaylock swayidle
              ;; Bar, launcher, notifications
              waybar fuzzel mako
              ;; Terminal
              foot
              ;; File manager
              thunar
              ;; Browser
              firefox

              ;; --- Áudio (PipeWire + ALSA + PulseCompat) ---
              pipewire wireplumber
              pavucontrol
              pulseaudio          ;; pactl, pacat

              ;; --- Bluetooth ---
              bluez               ;; bluetoothctl, etc.

              ;; --- Rede ---
              network-manager-applet
              blueman

              ;; --- Utilitários ---
              brightnessctl          ;; Controle de brilho
              grim slurp             ;; Screenshot
              playerctl              ;; Controle de mídia
              polkit-gnome           ;; Autenticação gráfica
              gnome-keyring          ;; Gerenciamento de senhas
              file htop              ;; Utilitários básicos

              ;; --- Shell ---
              fish

              ;; --- Fontes ---
              font-dejavu
              font-jetbrains-mono
              font-google-noto
              font-google-noto-emoji

              ;; --- Dev / Git ---
              git
              openssh

              ;; --- Impressão ---
              cups cups-filters
              ghostscript
              gutenprint          ;; drivers para Brother DCP-L2540DW

              %base-packages))

  ;; --- SERVICES ---
  (services
    (cons*

      ;; --- Login Manager (greetd) ---
      ;; Auto-loga na tty1 como "ka" e inicia fish.
      ;; O fish config.fish deve conter:
      ;;   if status is-login
      ;;       if test -z "$DISPLAY" -a -z "$WAYLAND_DISPLAY" -a (tty) = "/dev/tty1"
      ;;           exec sway
      ;;       end
      ;;   end
      (service greetd-service-type
               (greetd-configuration
                 (terminals '("tty1"))
                 (greeter-supplementary-groups
                   '("seat" "video" "input" "audio"))
                 (agreety
                   (greetd-agreety-session
                     (command (file-append fish "/bin/fish"))
                     (user "ka")))))

      ;; --- Áudio (PipeWire) ---
      ;; Nota: dbus, elogind, NetworkManager, bluetooth, avahi,
      ;; polkit, cups estão no %desktop-services abaixo.
      (service pipewire-service-type)
      (service wireplumber-service-type)

      ;; --- Power Management ---
      (service tlp-service-type
               (tlp-configuration
                 (cpu-scaling-governor-on-ac "performance")
                 (cpu-scaling-governor-on-bat "powersave")))
      (service thermald-service-type)

      ;; --- Sincronização de horário ---
      (service chrony-service-type)

      ;; --- SSH ---
      (service openssh-service-type)

      ;; --- Serviços base do desktop Guix ---
      ;; Inclui: elogind, dbus, polkit, NetworkManager,
      ;; bluetooth, avahi, cups, upower, udisks, etc.
      %desktop-services)))
