# AUR PKGBUILD installs from rust/target/wheels, but maturin writes to python/dist
sed -i 's#rust/target/wheels/\*\.whl#python/dist/*.whl#' PKGBUILD
grep -q 'python/dist/\*\.whl' PKGBUILD
