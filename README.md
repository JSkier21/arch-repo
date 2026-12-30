# arch-repo

My pacman repo, including `linux-lp`: Arch's `linux` with `CONFIG_LIVEPATCH=y`.
Use at your own risk; it may not be updated often and can break things.

## Use it

    curl -fsSLO https://github.com/JSkier21/arch-repo/releases/download/x86_64/jskier.asc
    gpg --show-keys jskier.asc    # D4A834F581B0B3E796A93EDA769F338E117CB32F
    sudo pacman-key --add jskier.asc
    sudo pacman-key --lsign-key D4A834F581B0B3E796A93EDA769F338E117CB32F

Add to `/etc/pacman.conf`:

    [jskier]
    SigLevel = Required
    Server = https://github.com/JSkier21/arch-repo/releases/download/x86_64

Then `sudo pacman -Sy linux-lp linux-lp-headers`.

## Layout

- `packages.txt`, `build.sh`: AUR packages, each built in a throwaway container.
- `fixups/<pkg>.sh`: applied to a broken AUR recipe before building.
- `linux-lp/`: kernel and live patch build scripts.
- `systemd/`: user timers for the build host.
- `x86_64/`: old packages from 2021, no longer updated.
