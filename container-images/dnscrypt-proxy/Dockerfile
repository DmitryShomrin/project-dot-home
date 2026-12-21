ARG NONROOT_UID=65532
ARG NONROOT_GID=65532

FROM alpine:3.25.0 AS build

WORKDIR /src

ARG DNSCRYPT_PROXY_VERSION=2.1.21

ADD https://github.com/DNSCrypt/dnscrypt-proxy/releases/download/${DNSCRYPT_PROXY_VERSION}/dnscrypt-proxy-linux_arm64-${DNSCRYPT_PROXY_VERSION}.tar.gz \
    /tmp/dnscrypt-proxy.tar.gz

RUN tar -xvzf /tmp/dnscrypt-proxy.tar.gz --strip 1

ARG NONROOT_UID
ARG NONROOT_GID

RUN addgroup -S -g ${NONROOT_GID} nonroot \
	&& adduser -S -g nonroot -h /home/nonroot -u ${NONROOT_UID} -D -G nonroot nonroot

# ----------------------------------------------------------------------------
FROM scratch

COPY --from=build /etc/passwd /etc/group /etc/
COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/
COPY --from=build --chown=nonroot:nonroot /home/nonroot /home/nonroot
COPY --from=build --chown=nonroot:nonroot /src/dnscrypt-proxy /usr/local/bin/

ARG NONROOT_UID

USER ${NONROOT_UID}

ENV PATH=$PATH:/usr/local/bin

ENTRYPOINT [ "dnscrypt-proxy" ]

CMD ["-version"]
