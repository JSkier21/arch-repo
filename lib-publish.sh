# Publish to the GitHub release "x86_64": packages, signatures and the pacman
# database are release assets. Signing happens here, on the build host.
GH_REPO=JSkier21/arch-repo
TAG_NAME=x86_64
REPO_NAME=jskier
REPO_URL=https://github.com/$GH_REPO/releases/download/$TAG_NAME
REPO_KEY=D4A834F581B0B3E796A93EDA769F338E117CB32F
REPO_DIR=$HOME/.local/share/arch-repo/repo
KEY_HOME=$HOME/kernel-lp/gnupg
mkdir -p "$REPO_DIR"

# GitHub answers some uploads with HTTP 500. The local database already lists
# the package by then, so a failure here would not be retried by a later run.
release_upload() {
    local try
    for try in 1 2 3 4 5; do
        gh release upload "$TAG_NAME" -R "$GH_REPO" --clobber "$@" && return 0
        sleep $(( try * 5 ))
    done
    return 1
}

upload() {
    ( flock 9; _upload "$@" ) 9>"$REPO_DIR/.lock"
}

_upload() {
    local f b db=$REPO_DIR/$REPO_NAME.db.tar.gz assets a
    gh release view "$TAG_NAME" -R "$GH_REPO" >/dev/null 2>&1 ||
        gh release create "$TAG_NAME" -R "$GH_REPO" --title "pacman repo (x86_64)" \
            --notes "Assets of the [$REPO_NAME] pacman repo. See the README." >/dev/null
    local new=()
    for f in "$@"; do
        b=$(basename "$f"); b=${b//:/.}          # GitHub renames ':' (epochs)
        if [[ -e $REPO_DIR/$b && ${FORCE:-0} != 1 ]] &&
           gh release view "$TAG_NAME" -R "$GH_REPO" --json assets --jq '.assets[].name' | grep -qxF "$b"; then
            echo "already published $b"; continue
        fi
        cp "$f" "$REPO_DIR/$b"
        GNUPGHOME=$KEY_HOME gpg --batch --yes --local-user "$REPO_KEY" --detach-sign -o "$REPO_DIR/$b.sig" "$REPO_DIR/$b" || return 1
        GNUPGHOME=$KEY_HOME repo-add -q -R --sign --key "$REPO_KEY" "$db" "$REPO_DIR/$b" || return 1
        new+=("$REPO_DIR/$b" "$REPO_DIR/$b.sig")
    done
    (( ${#new[@]} )) || return 0
    GNUPGHOME=$KEY_HOME gpg --armor --export "$REPO_KEY" > "$REPO_DIR/$REPO_NAME.asc"
    # packages first, then the database that points at them
    release_upload "${new[@]}" || return 1
    release_upload "$REPO_DIR/$REPO_NAME".{db,db.sig,files,files.sig,asc} || return 1
    # drop assets of versions repo-add has removed
    assets=$(gh release view "$TAG_NAME" -R "$GH_REPO" --json assets --jq '.assets[].name') || return 1
    for a in $assets; do
        [[ $a != *.pkg.tar.zst* || -e $REPO_DIR/$a ]] || gh release delete-asset "$TAG_NAME" "$a" -R "$GH_REPO" -y
    done
    printf 'published %s\n' "${new[@]##*/}" | grep -v '\.sig$'
}
