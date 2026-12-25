# Debian release to build on. zsh versions older than 5.9.1 need "bookworm": they
# use PCRE1, and do not compile with the toolchain of newer releases.
ARG debian=trixie

FROM bitnami/minideb:${debian} AS builder
WORKDIR /tmp/zsh-build
RUN . /etc/os-release; \
    case "$VERSION_CODENAME" in \
      bookworm) pcre=libpcre3-dev ;; \
      *) pcre=libpcre2-dev ;; \
    esac; \
    install_packages autoconf \
                     bsdextrautils \
                     ca-certificates \
                     gcc \
                     git \
                     groff \
                     libc6-dev \
                     libcap-dev \
                     libgdbm-dev \
                     libncurses-dev \
                     libtool \
                     make \
                     man-db \
                     $pcre \
                     texinfo \
                     yodl

ARG ref=master
# ZSH_PATCHLEVEL and apply-patches.sh need the commit history, but not old files
RUN git clone --quiet --filter=blob:none --no-checkout https://github.com/zsh-users/zsh . \
 && git -c advice.detachedHead=false checkout "$ref"

COPY scripts/apply-patches.sh /tmp/
COPY patches /tmp/patches
RUN /tmp/apply-patches.sh /tmp/patches

RUN ./Util/preconfig
RUN build_platform=x86_64; \
    case "$(dpkg --print-architecture)" in \
      arm64) \
        build_platform="aarch64" \
        ;; \
    esac; \
    ./configure --build=${build_platform}-unknown-linux-gnu \
                --prefix /usr \
                --enable-pcre \
                --enable-cap \
                --enable-gdbm \
                --enable-multibyte \
                --with-term-lib='ncursesw tinfo' \
                --with-tcsetpgrp
RUN make
RUN make -C Etc all FAQ FAQ.html
RUN if test "$ref" = "master" ; then install_packages cm-super-minimal texlive-fonts-recommended texlive-latex-base texlive-latex-recommended ghostscript ; fi
RUN if test "$ref" = "master" ; then make -C Doc everything ; fi
RUN make install DESTDIR=/tmp/zsh-install
RUN make install.info DESTDIR=/tmp/zsh-install || true

# "strict" fails the build on test failures, anything else only reports them:
# versions up to 5.2 hang in tests that use a TTY.
ARG tests=report
RUN useradd --create-home zshtest && chown -R zshtest /tmp/zsh-build
RUN if test "$tests" = "strict" ; then \
      su zshtest -c 'timeout 900 make test' ; \
    else \
      su zshtest -c 'timeout 300 make test' || echo "WARNING: zsh tests failed" ; \
    fi

FROM bitnami/minideb:${debian}
LABEL maintainer="https://github.com/zsh-users/zsh-docker"
WORKDIR /
COPY --from=builder /tmp/zsh-install /
RUN . /etc/os-release; \
    case "$VERSION_CODENAME" in \
      bookworm) pcre=libpcre3 ;; \
      *) pcre=libpcre2-8-0 ;; \
    esac; \
    install_packages libcap2 \
                     libgdbm6 \
                     libncursesw6 \
                     $pcre \
                     libtinfo6
CMD ["/usr/bin/zsh","-l"]
