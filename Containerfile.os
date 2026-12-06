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
    iproute iproute-tc \
    iptables-nft nftables conntrack-tools ethtool socat \
    iputils \
    git git-lfs \
    tmux \
    nano helix ripgrep fd-find \
    zsh zsh-autosuggestions zsh-syntax-highlighting \
    fish fzf \
    jq fastfetch \
    glibc-langpack-en \
    eza du-dust \
    dnf5-plugins \
    kubectl kind helm k9s \
    moby-engine docker-buildx docker-compose \
    clang llvm \
    gcc gcc-c++ llvm-devel clang-tools-extra lld lldb \
    compiler-rt libcxx-devel libcxxabi-devel \
    cmake ninja-build meson ccache bear gdb valgrind perf elfutils \
    binutils-devel zlib-ng-compat-devel libzstd-devel libxml2-devel \
    ncurses-devel libffi-devel python3-devel python3-psutil swig \
    clangd \
    golang gopls \
    golangci-lint delve bpftool libbpf-devel \
    nodejs npm sqlite-devel pam-devel git-lfs gnupg2 make yq \
    tshark \
    rustup \
    libcap-ng-devel libseccomp-devel openssl-devel libfdt-devel \
    dtc acpica-tools mtools dosfstools e2fsprogs qemu-img \
    musl-gcc musl-libc-static pkgconf-pkg-config \
    && dnf rm -y linux-firmware-* *-firmware fwupd* irqbalance thermald tuned btrfs-progs nvme-cli sssd* \
    && dnf autoremove -y \
    && dnf clean all

# Failing/useless on an RO systeml
RUN systemctl mask \
    bootloader-update.service \
    systemd-boot-random-seed.service \
    systemd-boot-update.service \
    bootc-fetch-apply-updates.timer \
    bootc-fetch-apply-updates.service

COPY 10-dns-resolved.conf /etc/NetworkManager/conf.d/10-dns-resolved.conf
RUN ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf

COPY 99_nocloud_ch.cfg /etc/cloud/cloud.cfg.d/99_nocloud_ch.cfg
COPY 10-cloud-hypervisor.toml /usr/lib/bootc/kargs.d/10-cloud-hypervisor.toml
COPY 10-virtio.conf /etc/dracut.conf.d/10-virtio.conf

# Use composefs as the primary generator
RUN rm -f /usr/lib/ostree/prepare-root.conf /etc/ostree/prepare-root.conf
COPY setup-root-conf.toml /usr/lib/composefs/setup-root-conf.toml

COPY zram-generator.conf /etc/systemd/zram-generator.conf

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
