# Nothing here comes from Docker Hub. The runner builds this image when a job
# starts, from a GitHub-hosted runner's shared IP, and Docker Hub refused those
# pulls (2026-12-16: "429 Too Many Requests: too many failed login attempts
# for username or IP address" fetching jnorwood/helm-docs). Alpine comes from
# Amazon ECR Public's copy of the Docker official images.
FROM public.ecr.aws/docker/library/alpine:3.18

LABEL "com.github.actions.name"="Helm Set Image Tag Action"
LABEL "com.github.actions.description"="A Github Action for automatically updating a Helm template image tag"
LABEL "com.github.actions.icon"="arrow-up"
LABEL "com.github.actions.color"="green"

LABEL "repository"="https://github.com/Nextdoor/helm-set-image-tag-action"
LABEL "homepage"="https://github.com/Nextdoor/helm-set-image-tag-action"
LABEL "maintainer"="diranged"

RUN apk --no-cache add bash yq git patch py-pip py3-ruamel.yaml gcc musl-dev python3-dev git-lfs curl
RUN git lfs install
RUN pip install pybump yamale yamllint pyyaml

# helm-docs 1.11.3 from its GitHub release (it was the jnorwood/helm-docs
# image), checked against the release's checksums.txt. A new version needs
# its checksums here too.
#
# No helm: entrypoint.sh never runs it (it was copied from alpine/helm).
RUN set -eu; \
    version=1.11.3; \
    case "$(apk --print-arch)" in \
      x86_64) arch=x86_64; sum=07efe78fd56de173e29f15ea5be2aa6f425d346bcd480aa229840b5405661cb2 ;; \
      aarch64) arch=arm64; sum=24b6734a8f979bc7674195e306c5dd9ffa62113fed86f2ce407fcd29013cfd2f ;; \
      *) echo "no helm-docs checksum for $(apk --print-arch)" >&2; exit 1 ;; \
    esac; \
    curl -fsSL -o /tmp/helm-docs.tgz "https://github.com/norwoodj/helm-docs/releases/download/v${version}/helm-docs_${version}_Linux_${arch}.tar.gz"; \
    echo "${sum}  /tmp/helm-docs.tgz" | sha256sum -c; \
    tar -xzf /tmp/helm-docs.tgz -C /usr/bin helm-docs; \
    rm /tmp/helm-docs.tgz; \
    helm-docs --version

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

ENTRYPOINT [ "/entrypoint.sh" ]
