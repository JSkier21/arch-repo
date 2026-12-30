# AUR PKGBUILD installs tui/ one directory too deep: "No module named bleachbit.tui"
sed -i 's#share/bleachbit/bleachbit/tui#share/bleachbit/tui#g' PKGBUILD
grep -q 'share/bleachbit/tui' PKGBUILD
