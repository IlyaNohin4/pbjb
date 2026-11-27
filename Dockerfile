# Set up build stage 
FROM ubuntu:18.04 AS buildstage
ENV DEBIAN_FRONTEND=noninteractive TZ=Europe/Amsterdam

RUN dpkg --add-architecture i386

RUN apt-get update && \
    apt-get -y install dh-autoreconf zip wget git build-essential make bc \
    libc6:i386 libncurses5:i386 libstdc++6:i386 

ENV ROOTDIR=/pocketbook-jailbreak
WORKDIR ${ROOTDIR}

# musl toolchain for static linking
RUN wget --timeout=20 --tries=2 https://toolchains.bootlin.com/downloads/releases/toolchains/armv7-eabihf/tarballs/armv7-eabihf--musl--stable-2018.11-1.tar.bz2
RUN tar -xvf armv7-eabihf--musl--stable-2018.11-1.tar.bz2
RUN rm armv7-eabihf--musl--stable-2018.11-1.tar.bz2

# Pocketbook SDK toolchain
RUN wget --timeout=20 --tries=2 https://github.com/ezdiy/pocketbook-sdk5/archive/master.tar.gz
RUN tar -xvf master.tar.gz
RUN rm master.tar.gz

# toolchain for kernel modules
# NOTE: the original releases.linaro.org archive host is dead (redirects to a
# contact page). Only Services.app's kernel modules need this toolchain;
# Jailbreak.app (root) does not. Try a few known mirrors, validating that we
# actually got an xz archive (not an HTML error page) before trusting it. If
# none work, carry on with an empty dir so the image still builds -
# `make Services.app` will simply fail later (handled as continue-on-error in CI).
RUN set -e; \
    FILE=gcc-linaro-4.9-2015.05-x86_64_arm-linux-gnueabihf.tar.xz; \
    for URL in \
      "https://releases.linaro.org/archive/15.05/components/toolchain/binaries/arm-linux-gnueabihf/$FILE" \
      "https://releases-ie.linaro.org/archive/15.05/components/toolchain/binaries/arm-linux-gnueabihf/$FILE" \
      "https://snapshots.linaro.org/components/toolchain/binaries/4.9-2015.05-1-rc1/arm-linux-gnueabihf/gcc-linaro-4.9-2015.05-1-rc1-x86_64_arm-linux-gnueabihf.tar.xz" \
    ; do \
      echo "Trying $URL"; \
      rm -f "$FILE"; \
      if wget -q --timeout=15 --tries=1 --connect-timeout=10 "$URL" -O "$FILE" && tar tf "$FILE" >/dev/null 2>&1; then \
        echo "OK: got valid archive from $URL"; \
        break; \
      fi; \
      rm -f "$FILE"; \
    done; \
    if [ -f "$FILE" ]; then \
      tar -xf "$FILE" && rm -f "$FILE"; \
    else \
      echo "WARNING: no working mirror found for kernel-module toolchain; Services.app kernel modules will fail to build, Jailbreak.app is unaffected"; \
      mkdir -p gcc-linaro-4.9-2015.05-x86_64_arm-linux-gnueabihf/bin; \
    fi

ENV PATH="${ROOTDIR}/pocketbook-sdk5-master/bin:${ROOTDIR}/armv7-eabihf--musl--stable-2018.11-1/bin:${ROOTDIR}/gcc-linaro-4.9-2015.05-x86_64_arm-linux-gnueabihf/bin:${PATH}"

WORKDIR /pbjb

CMD make
