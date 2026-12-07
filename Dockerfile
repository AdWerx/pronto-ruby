ARG RUBY_VERSION=4.0.10
ARG NODE_VERSION=26.13.0
ARG DEBIAN_RELEASE=trixie

FROM node:${NODE_VERSION}-${DEBIAN_RELEASE}-slim AS node

FROM ruby:${RUBY_VERSION}-slim-${DEBIAN_RELEASE}

LABEL maintainer="Josh Bielick <jbielick@adwerx.com>"

ARG ESLINT_VERSION="7.32.0"
ARG STYLELINT_VERSION="13.13.1"

COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s ../lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm && \
  ln -s ../lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx

RUN apt-get update && \
  apt-get install --no-install-recommends -y \
  build-essential \
  ca-certificates \
  cmake \
  git \
  pkg-config \
  libssl-dev \
  libyaml-dev \
  zlib1g-dev \
  libzstd-dev \
  yamllint \
  && rm -rf /var/lib/apt/lists/*

# The workspace GitHub mounts is owned by the runner user, not the container's root.
RUN git config --system --add safe.directory '*'

RUN npm install -g eslint@${ESLINT_VERSION} && npm cache clean --force;
RUN npm install -g stylelint@${STYLELINT_VERSION} && npm cache clean --force;

WORKDIR /runner

COPY Gemfile* ./

RUN bundle --retry 4

ENV BUNDLE_GEMFILE=/runner/Gemfile

COPY . ./

WORKDIR /data

ENTRYPOINT ["/runner/pronto"]
