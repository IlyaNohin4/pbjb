# Set up build stage 
FROM ubuntu:18.04 AS buildstage
ENV DEBIAN_FRONTEND=noninteractive TZ=Europe/Amsterdam

RUN dpkg --add-architecture i386

RUN apt-get update && \
    apt-get -y install dh-autoreconf zip wget git build-essential make bc ca-certificates \
    libc6:i386 libncurses5:i386 libstdc++6:i386 && \
    update-ca-certificates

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
# NOTE: the original wget'd Linaro archive (releases.linaro.org, 2015.05) is
# dead - the host now redirects to a contact page, so any .tar.xz downloaded
# from it is actually an HTML error page. The kernel Makefile only needs a
# working `arm-linux-gnueabihf-gcc` on PATH (CROSS_COMPILE=arm-linux-gnueabihf-),
# so instead of hunting for a working mirror of that exact old binary tarball,
# just install Ubuntu's own cross-compiler package - same binary name/prefix,
# served from the regular (reliable) Ubuntu archive mirrors.
RUN apt-get -y install gcc-arm-linux-gnueabihf

ENV PATH="${ROOTDIR}/pocketbook-sdk5-master/bin:${ROOTDIR}/armv7-eabihf--musl--stable-2018.11-1/bin:${PATH}"

WORKDIR /pbjb

CMD make
