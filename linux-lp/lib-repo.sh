# Shared by build-linux-lp and build-livepatch: publish to the Gitea registry.
# repo/ keeps a local copy, which is what the "already built" checks look at.
. "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/../lib-publish.sh"
publish() {
    local f
    for f in "$@"; do
        cp "$f" "$HOME/kernel-lp/repo/"
        upload "$HOME/kernel-lp/repo/$(basename "$f")"
    done
}
