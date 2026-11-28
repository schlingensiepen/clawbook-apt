#!/bin/bash
# Raises an upstream/<package>.env to the newest GitHub release of its
# publisher: VERSION, URL and SHA256. With --pull-request the change goes
# onto a new branch and into a pull request; nothing is merged or
# published by this script.
#
# Usage:
#   lib/update-upstream.sh [options] ENVFILE [REPO [FINGERPRINT]]
#   lib/update-upstream.sh [options] --list FILE
#
#   ENVFILE      e.g. upstream/hurl.env; when the file does not exist the
#                script says so and ends without error
#   REPO         OWNER/NAME on GitHub (default: taken from URL in ENVFILE)
#   FINGERPRINT  fingerprint of the primary key the publisher signs its
#                releases with. When given, the release must carry
#                SHA256SUMS.txt, SHA256SUMS.txt.asc and the key itself
#                (release-signing-key.asc); the key must have exactly this
#                fingerprint and the signature must be valid. Without it
#                only the asset digest of GitHub is used.
#   --list FILE  one target per line: ENVFILE [REPO [FINGERPRINT]];
#                empty lines and lines starting with # are skipped
#   --dry-run    change no file, only report
#   --pull-request   commit on a new branch, push it and open a pull
#                request (needs git, gh and GH_TOKEN); without this option
#                the env file is changed in place
#
# The .deb is downloaded and checked: SHA-256 against the asset digest of
# the release and against SHA256SUMS.txt, then Package and Architecture
# against the env file. VERSION becomes the Version field of the .deb.
#
# Needs: bash, curl, jq, dpkg (dpkg-deb), sha256sum; gpg for FINGERPRINT.
# GH_TOKEN (or GITHUB_TOKEN) raises the rate limit of the GitHub API.
set -euo pipefail

ROOT=$(cd "$(dirname "$0")/.." && pwd)
SUMS_NAME=SHA256SUMS.txt
KEY_NAME=release-signing-key.asc

DRY_RUN=0
PULL_REQUEST=0
LIST=
ARGS=()
while [ $# -gt 0 ]; do
  case $1 in
    --dry-run) DRY_RUN=1 ;;
    --pull-request) PULL_REQUEST=1 ;;
    --list) LIST=${2:?--list needs a file}; shift ;;
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    -*) echo "unknown option $1" >&2; exit 2 ;;
    *) ARGS+=("$1") ;;
  esac
  shift
done

say() { echo "update-upstream: $*"; }
# Every update runs in its own subshell (see the end of the file), so die
# ends this one target only.
die() { echo "update-upstream: $*" >&2; exit 1; }

TOKEN=${GH_TOKEN:-${GITHUB_TOKEN:-}}
api() {
  local auth=()
  [ -z "$TOKEN" ] || auth=(-H "Authorization: Bearer $TOKEN")
  curl -fsSL --retry 3 --retry-delay 5 -H "Accept: application/vnd.github+json" \
    -H "User-Agent: clawbook-apt-update-upstream" "${auth[@]}" "https://api.github.com/$1"
}
download() { curl -fsSL --retry 3 --retry-delay 5 -o "$2" "$1"; }

# value FILE NAME - value of NAME=... in an env file (not sourced: the file
# is only read as data)
value() { sed -n "s/^$2=//p" "$1" | tail -n 1; }

# asset_field JSON NAME FIELD
asset_field() { jq -r --arg n "$2" --arg f "$3" '.assets[] | select(.name == $n) | .[$f] // empty' <<<"$1"; }

# verify_signature DIR FINGERPRINT FILE - FILE.asc must be a valid
# signature by the key in DIR/$KEY_NAME, whose primary fingerprint must be
# FINGERPRINT.
verify_signature() {
  local dir=$1 want=$2 file=$3 home prim status
  home=$(mktemp -d)
  prim=$(gpg --homedir "$home" --batch --with-colons --show-keys "$dir/$KEY_NAME" 2>/dev/null \
    | awk -F: '$1 == "pub" { p = 1; n++; next } p && $1 == "fpr" { print $10; p = 0 }')
  if [ "$prim" != "$want" ]; then
    rm -rf "$home"
    die "$KEY_NAME has the fingerprint(s) '$(tr '\n' ' ' <<<"$prim")', expected $want"
  fi
  gpg --homedir "$home" --batch --quiet --import "$dir/$KEY_NAME" 2>/dev/null
  status=$(gpg --homedir "$home" --batch --status-fd 1 --verify "$file.asc" "$file" 2>/dev/null || true)
  gpgconf --homedir "$home" --kill all >/dev/null 2>&1 || true
  rm -rf "$home"
  # VALIDSIG: the last field is the fingerprint of the primary key.
  awk -v want="$want" '$2 == "VALIDSIG" && $NF == want { ok = 1 } END { exit !ok }' <<<"$status" \
    || die "$(basename "$file").asc is not a valid signature by $want"
}

# update ENVFILE [REPO [FINGERPRINT]] - run in a subshell, with TMP set
update() {
  local env=$1 repo=${2:-} fpr=${3:-}
  fpr=${fpr// /}
  case $env in /*) ;; *) env=$ROOT/$env ;; esac
  local rel=${env#"$ROOT"/}
  if [ ! -f "$env" ]; then
    say "$rel does not exist - nothing to do"
    return 0
  fi

  local package version arch url sha
  package=$(value "$env" PACKAGE); version=$(value "$env" VERSION); arch=$(value "$env" ARCH)
  url=$(value "$env" URL); sha=$(value "$env" SHA256)
  [ -n "$package" ] && [ -n "$version" ] && [ -n "$arch" ] && [ -n "$url" ] && [ -n "$sha" ] \
    || die "$rel: PACKAGE, VERSION, ARCH, URL or SHA256 is missing"

  local re='^https://github\.com/([^/]+/[^/]+)/releases/download/([^/]+)/([^/]+)$'
  [[ $url =~ $re ]] || die "$rel: URL is not a GitHub release asset"
  local url_repo=${BASH_REMATCH[1]} old_tag=${BASH_REMATCH[2]} old_file=${BASH_REMATCH[3]}
  [ -n "$repo" ] || repo=$url_repo
  [[ $repo =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || die "$rel: '$repo' is not OWNER/NAME"
  [ "${repo,,}" = "${url_repo,,}" ] || die "$rel: URL points to $url_repo, not to $repo"

  local json new_tag
  json=$(api "repos/$repo/releases/latest") || die "$rel: cannot read the latest release of $repo"
  new_tag=$(jq -r '.tag_name // empty' <<<"$json")
  [[ $new_tag =~ ^[A-Za-z0-9._+~-]+$ ]] || die "$rel: unusable tag '$new_tag' in $repo"
  local old_ver=${old_tag#v} new_ver=${new_tag#v}
  if ! dpkg --compare-versions "$new_ver" gt "$old_ver"; then
    say "$rel: $package $old_ver is the newest release of $repo ($new_tag)"
    return 0
  fi
  say "$rel: $repo has $new_tag, pinned is $old_tag"

  # The asset keeps its name, only the version in it changes.
  local new_file=${old_file//"$old_ver"/"$new_ver"}
  [ "$new_file" != "$old_file" ] || die "$rel: file name $old_file does not contain the version $old_ver"
  local new_url digest
  new_url=$(asset_field "$json" "$new_file" browser_download_url)
  [ -n "$new_url" ] || die "$rel: release $new_tag has no asset $new_file"
  [ "$new_url" = "https://github.com/$url_repo/releases/download/$new_tag/$new_file" ] \
    || die "$rel: unexpected download address $new_url"
  digest=$(asset_field "$json" "$new_file" digest)

  local tmp=$TMP
  download "$new_url" "$tmp/$new_file" || die "$rel: download of $new_url failed"
  local new_sha checked=""
  new_sha=$(sha256sum "$tmp/$new_file" | cut -d' ' -f1)
  if [ -n "$digest" ]; then
    [ "$digest" = "sha256:$new_sha" ] || die "$rel: asset digest $digest differs from the download ($new_sha)"
    checked="Asset-Digest des Releases"
  fi

  local sums_url
  sums_url=$(asset_field "$json" "$SUMS_NAME" browser_download_url)
  if [ -n "$sums_url" ]; then
    download "$sums_url" "$tmp/$SUMS_NAME"
    if [ -n "$fpr" ]; then
      local n u
      for n in "$SUMS_NAME.asc" "$KEY_NAME"; do
        u=$(asset_field "$json" "$n" browser_download_url)
        [ -n "$u" ] || die "$rel: release $new_tag has no $n, signature cannot be checked"
        download "$u" "$tmp/$n"
      done
      verify_signature "$tmp" "$fpr" "$tmp/$SUMS_NAME"
      checked="${checked:+$checked, }$SUMS_NAME mit gültiger Signatur des Schlüssels $fpr"
      # The .deb often has its own detached signature; check it as well.
      u=$(asset_field "$json" "$new_file.asc" browser_download_url)
      if [ -n "$u" ]; then
        download "$u" "$tmp/$new_file.asc"
        verify_signature "$tmp" "$fpr" "$tmp/$new_file"
        checked="$checked, Signatur $new_file.asc"
      fi
    else
      checked="${checked:+$checked, }$SUMS_NAME (Signatur nicht geprüft)"
    fi
    local listed
    listed=$(awk -v f="$new_file" '{ n = $2; sub(/^\*/, "", n) } n == f { print $1 }' "$tmp/$SUMS_NAME")
    [ "$listed" = "$new_sha" ] || die "$rel: $SUMS_NAME names '$listed' for $new_file, the download has $new_sha"
  elif [ -n "$fpr" ]; then
    die "$rel: release $new_tag has no $SUMS_NAME, signature cannot be checked"
  fi
  [ -n "$checked" ] || die "$rel: release $new_tag offers neither an asset digest nor $SUMS_NAME"

  local deb_package deb_version deb_arch
  deb_package=$(dpkg-deb -f "$tmp/$new_file" Package)
  deb_version=$(dpkg-deb -f "$tmp/$new_file" Version)
  deb_arch=$(dpkg-deb -f "$tmp/$new_file" Architecture)
  [ "$deb_package" = "$package" ] || die "$rel: the .deb is package $deb_package, not $package"
  [ "$deb_arch" = "$arch" ] || die "$rel: the .deb is for $deb_arch, not $arch"
  [[ $deb_version =~ ^[A-Za-z0-9.+~:-]+$ ]] || die "$rel: unusable version '$deb_version' in the .deb"
  dpkg --compare-versions "$deb_version" gt "$version" \
    || die "$rel: version $deb_version of the .deb is not newer than $version"

  say "$rel: $package $version -> $deb_version"
  say "  URL=$new_url"
  say "  SHA256=$new_sha"
  say "  checked: $checked"
  if [ "$DRY_RUN" = 1 ]; then
    say "  dry run, $rel not changed"
    return 0
  fi

  local branch=upstream/$package-$deb_version
  branch=${branch//[~:]/-}
  if [ "$PULL_REQUEST" = 1 ]; then
    if git -C "$ROOT" ls-remote --exit-code --heads origin "$branch" >/dev/null 2>&1; then
      say "  branch $branch exists already - pull request is open or was declined, nothing to do"
      return 0
    fi
    git -C "$ROOT" checkout -q -b "$branch"
  fi

  sed -i -e "s|^VERSION=.*|VERSION=$deb_version|" -e "s|^URL=.*|URL=$new_url|" \
    -e "s|^SHA256=.*|SHA256=$new_sha|" "$env"

  [ "$PULL_REQUEST" = 1 ] || return 0

  # Places that still name the old version (README, Depends) - for the reviewer.
  local mentions
  mentions=$(cd "$ROOT" && grep -rnF -- "$old_ver" README.md packages upstream 2>/dev/null \
    | grep -vE '/(package-lock\.json|requirements\.txt):' | head -n 20 | sed 's/^/    /' || true)
  local body=$tmp/body.md
  {
    echo "Neues Release von [$repo](https://github.com/$repo/releases/tag/$new_tag):"
    echo "\`$package\` $version → $deb_version."
    echo
    echo "Geändert ist nur \`$rel\` (VERSION, URL, SHA256)."
    echo
    echo "Geprüft: $checked. Paketname und Architektur der .deb stimmen mit \`$rel\` überein."
    echo
    echo "Vor dem Merge bitte:"
    echo
    echo "- Die Prüfung \`check\` abwarten (Bau und Installationstest im clawbook-Image)."
    echo "  Sie wurde für diesen Branch eigens gestartet und steht im Reiter Actions."
    echo "- Die Release-Notes des Herausgebers lesen."
    echo "- Prüfen, ob Paketdefinitionen oder Doku die alte Version nennen."
    if [ -n "$mentions" ]; then
      echo
      echo "Stellen, die noch \`$old_ver\` nennen:"
      echo
      echo '```'
      echo "$mentions"
      echo '```'
    fi
    echo
    echo "Dieser Pull Request wurde automatisch angelegt. Er wird nicht automatisch"
    echo "gemergt; ein Merge nach \`main\` veröffentlicht das Paket."
  } > "$body"

  (
    cd "$ROOT"
    # Whatever happens from here on: back to the starting commit, so the
    # next target does not build on this branch.
    trap 'git checkout -q -f "$BASE_REF"' EXIT
    git add -- "$rel"
    git -c user.name="github-actions[bot]" \
        -c user.email="41898282+github-actions[bot]@users.noreply.github.com" \
        commit -q -m "$package: $version -> $deb_version (upstream release $new_tag)"
    git push -q origin "$branch"
    gh pr create --base "$BASE" --head "$branch" \
      --title "$package $deb_version (Release $new_tag des Herausgebers)" --body-file "$body"
    # Pull requests opened with the workflow token start no workflows; the
    # check is started by hand instead (shown under Actions for the branch).
    gh workflow run check.yml --ref "$branch" \
      || echo "update-upstream: could not start check.yml for $branch; start it by hand" >&2
  )
}

if [ "$PULL_REQUEST" = 1 ]; then
  BASE=${BASE:-$(git -C "$ROOT" rev-parse --abbrev-ref HEAD)}
  BASE_REF=$(git -C "$ROOT" rev-parse HEAD)
  [ -z "$(git -C "$ROOT" status --porcelain --untracked-files=no)" ] \
    || { echo "update-upstream: working tree is not clean" >&2; exit 1; }
fi

# run_update ARGS... - one target in a subshell with errexit; a failure
# does not stop the other targets.
run_update() {
  local rc
  TMP=$(mktemp -d)
  set +e
  ( set -e; update "$@" )
  rc=$?
  set -e
  rm -rf "$TMP"
  return $rc
}

RC=0
if [ -n "$LIST" ]; then
  [ ${#ARGS[@]} = 0 ] || { echo "update-upstream: --list takes no further arguments" >&2; exit 2; }
  [ -f "$LIST" ] || { echo "update-upstream: $LIST does not exist" >&2; exit 1; }
  while read -r env repo fpr _; do
    case $env in ''|'#'*) continue ;; esac
    run_update "$env" "$repo" "$fpr" || RC=1
  done < "$LIST"
else
  [ ${#ARGS[@]} -ge 1 ] && [ ${#ARGS[@]} -le 3 ] || { echo "usage: $0 [--dry-run] [--pull-request] ENVFILE [REPO [FINGERPRINT]]" >&2; exit 2; }
  run_update "${ARGS[@]}" || RC=1
fi
exit $RC
