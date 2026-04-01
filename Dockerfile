FROM rust:1.90-bookworm AS builder

WORKDIR /build

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        clang \
        cmake \
        git \
        libclang-dev \
        libsodium-dev \
        pkg-config \
        sqlite3 \
        protobuf-compiler \
    && rm -rf /var/lib/apt/lists/*

ENV DATABASE_URL=sqlite:///build/db_v2.sqlite3

COPY Cargo.toml Cargo.lock build.rs ./
COPY src ./src
COPY libs ./libs

RUN sqlite3 /build/db_v2.sqlite3 "create table if not exists peer (guid blob primary key not null, id varchar(100) not null, uuid blob not null, pk blob not null, created_at datetime not null default(current_timestamp), user blob, status tinyint, note varchar(300), info text not null) without rowid;" \
    && sqlite3 /build/db_v2.sqlite3 "create unique index if not exists index_peer_id on peer (id);" \
    && sqlite3 /build/db_v2.sqlite3 "create index if not exists index_peer_user on peer (user);" \
    && sqlite3 /build/db_v2.sqlite3 "create index if not exists index_peer_created_at on peer (created_at);" \
    && sqlite3 /build/db_v2.sqlite3 "create index if not exists index_peer_status on peer (status);"

RUN cargo build --release --bin hbbs --bin hbbr

FROM debian:bookworm-slim

WORKDIR /root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        libsodium23 \
        sqlite3 \
        tzdata \
    && rm -rf /var/lib/apt/lists/*

COPY --from=builder /build/target/release/hbbs /usr/local/bin/hbbs
COPY --from=builder /build/target/release/hbbr /usr/local/bin/hbbr

EXPOSE 21115 21116 21116/udp 21117 21118 21119

VOLUME ["/root"]

CMD ["hbbs"]
