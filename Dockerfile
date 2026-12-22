# SOURCE_DATE_EPOCH to set to make reproducible builds with 0 as timestamp
ARG SOURCE_DATE_EPOCH=${SOURCE_DATE_EPOCH:-"999"}
# ALPINE_VERSION (recommended) sets the alpine linux version for the build
ARG ALPINE_VERSION="3.24"
# PHP_VERSION (recommended) sets the php version for the build
ARG PHP_VERSION="85"
# HOME (optional) defines default build dir
ARG HOME="/app"
# TIMEZONE (optional) set to UTC by default to be universal
ARG TIMEZONE="UTC"
# LANG (optional) defines user UI
ARG LANG="C.UTF-8"
# source (required) is an URL to php ext source (file or git)
ARG source=
# name (required) is a php extension name
ARG name=${name:-}
# depends (optional) is a list of required packages
ARG depends=
# build_depends (optional) is a list of build dependencies
ARG build_depends=
# configure_options (optional) additional ./configure arguments list
ARG configure_options=
# make_options (optional) additional make arguments
ARG make_options=
# exports (optional) additional exports
ARG exports=

# builder docker image suitable to build alpine php-extension
FROM alpine:${ALPINE_VERSION} AS builder
ARG SOURCE_DATE_EPOCH
ARG HOME
ARG TIMEZONE
ARG LANG
ARG PHP_VERSION

ARG depends
ARG build_depends
RUN apk add --no-cache ca-certificates build-base make gcc autoconf automake libtool git perl zip gawk shadow curl \
  ${depends} ${build_depends} php${PHP_VERSION} php${PHP_VERSION}-dev

# build is ready but dirty (with all build-requirements) image containing php-extensions
FROM builder AS build
ARG SOURCE_DATE_EPOCH
ARG PHP_VERSION
ARG HOME
ARG TIMEZONE
ARG LANG

ARG source
ARG name
ARG depends
ARG build_depends

ARG configure_options
ARG make_options
ARG exports

RUN mkdir -p ${HOME}
WORKDIR ${HOME}
ADD ${source} .
RUN phpize && ./configure --with-${name} ${configure_options} && make ${make_options} && /bin/mv modules/${name}.so ${exports} /
RUN echo "extension=${name}.so" > /${name}.ini

# release is final exports (.ini + .so)
FROM scratch AS release
ARG SOURCE_DATE_EPOCH
ARG PHP_VERSION
ARG HOME
ARG TIMEZONE
ARG LANG

ARG name

COPY --from=build /${name}.so /
COPY --from=build /${name}.ini /etc/php${PHP_VERSION}/conf.d/${name}.ini
