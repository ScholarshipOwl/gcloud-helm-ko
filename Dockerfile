# Now copy it into our base image.
FROM google/cloud-sdk

ARG GO_VERSION=1.23.0
ARG HELM_VERSION=3.22.0
ARG HELMFILE_VERSION=1.8.0
ARG HELM_DIFF_VERSION=v3.15.13

WORKDIR /usr/src/
RUN apt-get update -qqy \
    && apt-get install -qqy --no-install-recommends \
        bash curl ca-certificates git wget jq \
    && wget https://dl.google.com/go/go${GO_VERSION}.linux-amd64.tar.gz \
    && tar -C /usr/local -xzf go${GO_VERSION}.linux-amd64.tar.gz \
    && rm -rf go${GO_VERSION}.linux-amd64.tar.gz \
    && curl -fsSL https://get.helm.sh/helm-v${HELM_VERSION}-linux-amd64.tar.gz | tar xz \
    && mv linux-amd64/helm /usr/local/bin/helm \
    && rm -rf linux-amd64 \
    && rm -rf /var/lib/apt/lists/*

ENV PATH=$PATH:/usr/local/go/bin
ENV GOBIN=/usr/local/bin
RUN go install github.com/google/ko@latest

RUN curl -fsSL "https://github.com/GoogleCloudPlatform/docker-credential-gcr/releases/download/v2.0.0/docker-credential-gcr_linux_amd64-2.0.0.tar.gz" \
    | tar xz --to-stdout ./docker-credential-gcr > /usr/local/bin/docker-credential-gcr \
    && chmod +x /usr/local/bin/docker-credential-gcr

# Install gcrane to copy images between Artifact registry repositories
RUN curl -L https://github.com/google/go-containerregistry/releases/latest/download/go-containerregistry_Linux_x86_64.tar.gz \
    -o go-containerregistry.tar.gz \
    && tar -zxvf go-containerregistry.tar.gz \
    && chmod +x gcrane \
    && mv gcrane /usr/local/bin/

# Install helmfile and required helm diff plugin
RUN curl -fsSL https://github.com/helmfile/helmfile/releases/download/v${HELMFILE_VERSION}/helmfile_${HELMFILE_VERSION}_linux_amd64.tar.gz \
    --output /bin/helmfile_${HELMFILE_VERSION}_linux_amd64.tar.gz \
    && tar xzf  /bin/helmfile_${HELMFILE_VERSION}_linux_amd64.tar.gz -C /bin \
    && helm plugin install https://github.com/databus23/helm-diff --version ${HELM_DIFF_VERSION}

COPY docker-entrypoint.sh /
RUN chmod +x /docker-entrypoint.sh

ENTRYPOINT [ "/docker-entrypoint.sh" ]
