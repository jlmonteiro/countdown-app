FROM debian:bookworm-slim

ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=${USER_UID}

# System dependencies for Blood (LLVM/Clang native compilation), git, sudo, and hook scripts (jq)
RUN apt-get update && export DEBIAN_FRONTEND=noninteractive \
    && apt-get install -y --no-install-recommends \
        build-essential \
        clang \
        lld \
        curl \
        ca-certificates \
        git \
        jq \
        sudo \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/*

# Create non-root dev user
RUN groupadd --gid ${USER_GID} ${USERNAME} \
    && useradd --uid ${USER_UID} --gid ${USER_GID} -m -s /bin/bash ${USERNAME} \
    && echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} \
    && chmod 0440 /etc/sudoers.d/${USERNAME}

# Install Blood as the non-root dev user
USER ${USERNAME}
RUN curl -fsSL https://blood-lang.org/install.sh | sh

ENV PATH="/home/${USERNAME}/.blood/bin:${PATH}"
