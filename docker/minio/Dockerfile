FROM golang:1.24-bookworm AS builder

WORKDIR /src

RUN git clone --depth 1 --branch RELEASE.2025-09-07T16-13-09Z https://github.com/minio/minio.git .

RUN CGO_ENABLED=0 go build -p 2 -o /out/minio .

FROM debian:bookworm-slim

COPY --from=builder /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/ca-certificates.crt
COPY --from=builder /out/minio /usr/local/bin/minio

ENTRYPOINT ["minio"]