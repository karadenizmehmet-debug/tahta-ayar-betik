FROM node:22-bookworm
COPY sudo-taklit.c systemctl-taklit /tmp/
RUN gcc -O2 -o /usr/bin/sudo /tmp/sudo-taklit.c -lcrypt && chmod 4755 /usr/bin/sudo && \
    install -m 755 /tmp/systemctl-taklit /usr/bin/systemctl && rm /tmp/sudo-taklit.c /tmp/systemctl-taklit && \
    groupadd -f sudo && useradd -m -s /bin/bash ogretmen && useradd -m -s /bin/bash etapadmin && usermod -aG sudo etapadmin && \
    printf 'PRETTY_NAME="Pardus ETAP 23.5 (taklit, Debian 12)"\nNAME="Pardus"\nID=pardus\nVERSION_ID="23.5"\nETAP_VERSION=23.5\n' > /etc/os-release && \
    mkdir -p /etc/lightdm/lightdm.conf.d /etc/systemd/system
