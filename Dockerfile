FROM phoronix/pts:latest@sha256:cfd4f4fc6c294670ec3fe7fc3f0583c59d5329b93693a6a2e9ba282f83c8bc7a

ENV DEBIAN_FRONTEND=noninteractive \
    HOME=/benchmark/pts-home \
    PTS_USER_PATH_OVERRIDE=/benchmark/pts-user/ \
    PTS_USER_PATH=/benchmark/pts-user \
    PTS_TEST_RESULTS_PATH=/benchmark/pts-results \
    TEST_RESULTS_DIR=/benchmark/pts-results \
    PTS_TEST_INSTALL_ROOT_PATH=/benchmark/pts-cache/installed-tests/ \
    TEST_DIRECTORY=/benchmark/work

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        wget \
        curl \
        git \
        unzip \
        xz-utils \
        bzip2 \
        tar \
        build-essential \
        pkg-config \
        cmake \
        zlib1g-dev \
        libssl-dev \
        libaio-dev \
        libnuma-dev \
        nasm \
        yasm \
        autoconf \
        automake \
        libtool \
        php-cli \
        php-xml \
        php-json \
        php-mbstring \
        python3 \
        python3-pip \
        python3-yaml \
        python-is-python3 \
        procps \
        psmisc \
        util-linux \
        gawk \
        sed \
        grep \
        coreutils \
        findutils \
        p7zip-full \
        fio \
        redis-server \
        nginx \
    && update-ca-certificates \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/unraid-phoronix-benchmark

COPY README.md /opt/unraid-phoronix-benchmark/README.md
COPY scripts/ /opt/unraid-phoronix-benchmark/scripts/
COPY test-suites/ /opt/unraid-phoronix-benchmark/test-suites/
COPY unraid-template/unraid-phoronix-benchmark.xml /opt/unraid-phoronix-benchmark/templates/unraid-phoronix-benchmark.xml

RUN chmod 0755 \
        /opt/unraid-phoronix-benchmark/scripts/entrypoint.sh \
        /opt/unraid-phoronix-benchmark/scripts/init-benchmark-env.sh \
        /opt/unraid-phoronix-benchmark/scripts/run-default.sh \
        /opt/unraid-phoronix-benchmark/scripts/run-media-extra.sh \
        /opt/unraid-phoronix-benchmark/scripts/run-storage-safe.sh \
        /opt/unraid-phoronix-benchmark/scripts/run-long-cpu.sh \
        /opt/unraid-phoronix-benchmark/scripts/run-summary.sh \
        /opt/unraid-phoronix-benchmark/scripts/summarize-results.php \
        /opt/unraid-phoronix-benchmark/scripts/create-final-merged.php

ENTRYPOINT ["/opt/unraid-phoronix-benchmark/scripts/entrypoint.sh"]
CMD []
