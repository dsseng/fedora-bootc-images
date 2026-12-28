FROM quay.io/fedora/fedora-bootc:45

RUN dnf update -y && dnf install -y --setopt=install_weak_deps=False \
    systemd-boot-unsigned \
    cloud-init \
    systemd-resolved \
    NetworkManager \
    clatd \
    openssh-server \
    sudo \
    zram-generator \
    curl wget \
    tar \
    procps-ng htop \
    iproute iproute-tc iperf3 \
    iptables-nft nftables conntrack-tools ethtool socat \
    iputils \
    git git-lfs \
    tmux rclone restic qalculate \
    nano helix ripgrep fd-find \
    zsh zsh-autosuggestions zsh-syntax-highlighting \
    fish fzf atuin \
    jq fastfetch onefetch \
    glibc-langpack-en \
    eza du-dust xxd tree bat diffoscope pgpdump 7zip-standalone \
    dnf5-plugins \
    kubectl kind helm k9s \
    moby-engine docker-buildx docker-compose \
    clang llvm clang-devel llvm-devel \
    gcc gcc-c++ clang-tools-extra lld lldb mold \
    compiler-rt libcxx-devel libcxxabi-devel libunwind-devel glibc-static \
    cmake ninja-build meson ccache bear gdb valgrind perf elfutils \
    binutils-devel zlib-ng-compat-devel libzstd-devel libxml2-devel \
    ncurses-devel libffi-devel python3-devel python3-psutil uv swig \
    clangd \
    golang gopls \
    golangci-lint delve bpftool libbpf-devel \
    nodejs24-npm sqlite-devel pam-devel git-lfs gnupg2 make yq \
    tshark \
    rustup \
    libcap-ng-devel libseccomp-devel openssl-devel libfdt-devel \
    dtc acpica-tools mtools dosfstools e2fsprogs qemu-img \
    musl-gcc musl-libc-static pkgconf-pkg-config \
    waypipe xwayland-satellite mesa-dri-drivers vulkan-loader mesa-vulkan-drivers \
    gstreamer1-devel gstreamer1-plugins-good gstreamer1-plugins-bad-free-devel \
    glib2-devel gobject-introspection \
    rubberband-devel boost-devel alsa-lib-devel glib2-devel glibmm2.4-devel \
    libsndfile-devel libcurl-devel libarchive-devel liblo-devel aubio-devel \
    cairo-devel cairomm-devel fluidsynth-devel fontconfig-devel libX11-devel \
    libXext-devel libXrandr-devel libltc-devel pango-devel pangomm-devel \
    readline-devel serd-devel sord-devel taglib-devel vamp-plugin-sdk-devel \
    libjpeg-turbo-devel lv2-devel sratom-devel lilv-devel libXi-devel \
    liblrdf-devel cppunit-devel readline-static which libgit2_1.9-devel \
    abseil-cpp-devel libwebsockets-devel qm-dsp1.7-devel glslang webkit2gtk4.1-devel \
    vulkan-devel spirv-tools glm-devel libsecret-devel pahole libXinerama-devel \
    gtest-devel bison byacc flex bc python3-mako spirv-llvm-translator-devel \
    wayland-protocols-devel dbus-devel expat-devel freetype-devel gperf \
    harfbuzz-devel libtool libXcursor-devel libxkbcommon-devel \
    libxkbcommon-x11-devel libXmu-devel mesa-libEGL-devel mesa-libGL-devel \
    && dnf rm -y linux-firmware-* *-firmware fwupd* irqbalance thermald tuned btrfs-progs nvme-cli sssd* \
    && dnf autoremove -y \
    && dnf clean all

RUN RUSTUP_HOME=/usr/local/rustup CARGO_HOME=/usr/local/cargo rustup-init -y --no-modify-path \
    --profile minimal \
    --default-toolchain stable \
    --component clippy --component rustfmt --component rust-analyzer --component rust-src

# Failing/useless on an RO systeml
RUN systemctl mask \
    bootloader-update.service \
    systemd-boot-random-seed.service \
    systemd-boot-update.service \
    bootc-fetch-apply-updates.timer \
    bootc-fetch-apply-updates.service \
    systemd-tmpfiles-clean.timer \
    avahi-daemon.service

COPY 10-dns-resolved.conf /etc/NetworkManager/conf.d/10-dns-resolved.conf
RUN ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

COPY 99_nocloud_ch.cfg /etc/cloud/cloud.cfg.d/99_nocloud_ch.cfg
COPY 10-cloud-hypervisor.toml /usr/lib/bootc/kargs.d/10-cloud-hypervisor.toml
COPY 10-virtio.conf /etc/dracut.conf.d/10-virtio.conf

# Use composefs as the primary generator
RUN rm -f /usr/lib/ostree/prepare-root.conf /etc/ostree/prepare-root.conf
COPY setup-root-conf.toml /usr/lib/composefs/setup-root-conf.toml

COPY zram-generator.conf /etc/systemd/zram-generator.conf

RUN ldconfig

RUN systemctl enable \
    systemd-resolved.service \
    NetworkManager.service \
    cloud-init-local.service \
    cloud-config.service \
    cloud-final.service \
    sshd.service

RUN kver=$(cd /usr/lib/modules && echo *) && \
    dracut -vf /usr/lib/modules/$kver/initramfs.img $kver

RUN bootc container lint
