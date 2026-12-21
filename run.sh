#!/bin/bash
# The tools entrypoint.sh uses, into a directory of the runner's temp space,
# then entrypoint.sh with them first on PATH (action.yml). Each binary comes
# from its GitHub release and is checked against the checksum here; a new
# version needs its checksums too. The same versions as the Docker image had:
# yq from Alpine 3.18 (4.33.3), helm-docs 1.11.3.
set -euo pipefail

tools=$(mktemp -d "${RUNNER_TEMP:-/tmp}/helm-set-image-tag.XXXXXX")
mkdir -p "$tools/bin"

case "$(uname -m)" in
  x86_64)
    yq_arch=amd64; yq_sum=4ee662847c588c3ef2fec8bfb304e8739e3dbaba87ccb9a608d691c88f5b64dc
    hd_arch=x86_64; hd_sum=07efe78fd56de173e29f15ea5be2aa6f425d346bcd480aa229840b5405661cb2 ;;
  aarch64 | arm64)
    yq_arch=arm64; yq_sum=15925a972d268bcb0a7aa2236c7e5925b7a3ba4b5569bb57e943db7e8c6f834f
    hd_arch=arm64; hd_sum=24b6734a8f979bc7674195e306c5dd9ffa62113fed86f2ce407fcd29013cfd2f ;;
  *) echo "no yq or helm-docs checksum for $(uname -m)" >&2; exit 1 ;;
esac

fetch() { # url sha256 file
  curl -fsSL --retry 3 -o "$3" "$1"
  echo "$2  $3" | sha256sum -c --quiet
}

# yq 4.33.3 (mikefarah): SHA-256 from the release's `checksums` file.
fetch "https://github.com/mikefarah/yq/releases/download/v4.33.3/yq_linux_${yq_arch}" "$yq_sum" "$tools/bin/yq"
chmod +x "$tools/bin/yq"

# helm-docs 1.11.3: SHA-256 from the release's checksums.txt.
fetch "https://github.com/norwoodj/helm-docs/releases/download/v1.11.3/helm-docs_1.11.3_Linux_${hd_arch}.tar.gz" "$hd_sum" "$tools/helm-docs.tgz"
tar -xzf "$tools/helm-docs.tgz" -C "$tools/bin" helm-docs

# pybump (bump_level) in its own virtualenv: Ubuntu's system Python refuses
# a plain pip install (PEP 668). pipx if this Python has no venv.
if python3 -m venv "$tools/venv"; then
  "$tools/venv/bin/pip" install --quiet --disable-pip-version-check pybump==1.14.6
  ln -s "$tools/venv/bin/pybump" "$tools/bin/pybump"
else
  PIPX_HOME="$tools/pipx" PIPX_BIN_DIR="$tools/bin" pipx install --quiet pybump==1.14.6
fi

export PATH="$tools/bin:$PATH"
yq --version
helm-docs --version
exec "$GITHUB_ACTION_PATH/entrypoint.sh"
