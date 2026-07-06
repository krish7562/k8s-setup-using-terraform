#!/bin/bash

set -euxo pipefail

KUBERNETES_VERSION="v1.32"
CRIO_VERSION="v1.32"
MASTER_PRIVATE_IP="${master_private_ip}"

swapoff -a
sed -i '/swap/d' /etc/fstab

modprobe overlay
modprobe br_netfilter

cat <<EOF >/etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward = 1
EOF

sysctl --system

apt-get update

apt-get install -y \
  curl \
  gpg \
  apt-transport-https \
  ca-certificates

mkdir -p /etc/apt/keyrings

curl -fsSL \
https://pkgs.k8s.io/core:/stable:/$${KUBERNETES_VERSION}/deb/Release.key \
| gpg --dearmor \
-o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] \
https://pkgs.k8s.io/core:/stable:/$${KUBERNETES_VERSION}/deb/ /" \
> /etc/apt/sources.list.d/kubernetes.list

curl -fsSL \
https://download.opensuse.org/repositories/isv:/cri-o:/stable:/$${CRIO_VERSION}/deb/Release.key \
| gpg --dearmor \
-o /etc/apt/keyrings/crio-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/crio-apt-keyring.gpg] \
https://download.opensuse.org/repositories/isv:/cri-o:/stable:/$${CRIO_VERSION}/deb/ /" \
> /etc/apt/sources.list.d/crio.list

apt-get update

apt-get install -y \
  cri-o \
  kubelet \
  kubeadm

systemctl enable crio
systemctl start crio

systemctl enable kubelet

echo "===== Waiting for kubeadm join command from master ====="
for i in $(seq 1 60); do
  if curl -fsSL http://$MASTER_PRIVATE_IP:8080/kubeadm_join_command.sh -o /tmp/kubeadm_join_command.sh; then
    chmod +x /tmp/kubeadm_join_command.sh
    bash /tmp/kubeadm_join_command.sh
    echo "Worker successfully joined the cluster."
    break
  fi
  echo "Waiting for master join command... ($i/60)"
  sleep 10
done

echo "Worker setup completed."
