FROM debian:trixie

ARG codex_VERSION
ARG BUILD_VERSION
ARG FULL_VERSION
ARG ARCH
ARG CODEX_PACKAGE

RUN mkdir -p /output/usr/bin /output/usr/lib/codex /output/usr/share/doc/codex /output/DEBIAN

# Upstream's package layout, unchanged (modes normalised by build_debian.sh)
COPY ${CODEX_PACKAGE}/ /output/usr/lib/codex/
RUN ln -s ../lib/codex/bin/codex /output/usr/bin/codex

COPY output/DEBIAN/control /output/DEBIAN/
COPY output/DEBIAN/postinst /output/DEBIAN/postinst
COPY output/copyright /output/usr/share/doc/codex/
COPY output/changelog.Debian /output/usr/share/doc/codex/
COPY output/README.md /output/usr/share/doc/codex/
RUN sed -i "s/FULL_VERSION/$FULL_VERSION/" /output/usr/share/doc/codex/changelog.Debian \
 && gzip -9n /output/usr/share/doc/codex/changelog.Debian \
 && chmod 644 /output/DEBIAN/control /output/usr/share/doc/codex/* \
 && chmod 755 /output/DEBIAN/postinst
RUN sed -i "s/codex_VERSION/$codex_VERSION/" /output/DEBIAN/control
RUN sed -i "s/BUILD_VERSION/$BUILD_VERSION/" /output/DEBIAN/control
RUN sed -i "s/SUPPORTED_ARCHITECTURES/$ARCH/" /output/DEBIAN/control
RUN sed -i "s/^Installed-Size:.*/Installed-Size: $(du -sk --exclude=DEBIAN /output | cut -f1)/" /output/DEBIAN/control

RUN dpkg-deb -Zxz --build /output /codex_${FULL_VERSION}.deb
