#!/bin/bash

set -euxo pipefail

KUBERNETES_VERSION="v1.32"
CRIO_VERSION="v1.32"
MASTER_PRIVATE_IP=$(curl -s http://169.254.169.254/latest/meta-data/local-ipv4)

echo "===== Preparing Node ====="
echo "Master Private IP: $MASTER_PRIVATE_IP"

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

echo "===== Installing Dependencies ====="

apt-get update

apt-get install -y \
  curl \
  gpg \
  apt-transport-https \
  ca-certificates \
  software-properties-common

mkdir -p /etc/apt/keyrings

echo "===== Adding Kubernetes Repository ====="

curl -fsSL \
https://pkgs.k8s.io/core:/stable:/${KUBERNETES_VERSION}/deb/Release.key \
| gpg --dearmor \
-o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] \
https://pkgs.k8s.io/core:/stable:/${KUBERNETES_VERSION}/deb/ /" \
> /etc/apt/sources.list.d/kubernetes.list

echo "===== Adding CRI-O Repository ====="

curl -fsSL \
https://download.opensuse.org/repositories/isv:/cri-o:/stable:/${CRIO_VERSION}/deb/Release.key \
| gpg --dearmor \
-o /etc/apt/keyrings/crio-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/crio-apt-keyring.gpg] \
https://download.opensuse.org/repositories/isv:/cri-o:/stable:/${CRIO_VERSION}/deb/ /" \
> /etc/apt/sources.list.d/crio.list

echo "===== Installing Kubernetes and CRI-O ====="

apt-get update

apt-get install -y \
  cri-o \
  kubelet \
  kubeadm \
  kubectl \
  python3

apt-mark hold kubelet kubeadm kubectl

echo "===== Starting CRI-O ====="

systemctl daemon-reload
systemctl enable crio
systemctl start crio

systemctl enable kubelet

echo "===== Initializing Kubernetes Master ====="

#kubeadm init \
#  --pod-network-cidr=192.168.0.0/16

kubeadm init \
  --apiserver-advertise-address=$MASTER_PRIVATE_IP \
  --pod-network-cidr=192.168.0.0/16  \
  --cri-socket=unix:///var/run/crio/crio.sock


echo "===== Configuring kubectl ====="

mkdir -p /root/.kube

cp -i /etc/kubernetes/admin.conf /root/.kube/config

export KUBECONFIG=/root/.kube/config

echo "Waiting for kube-apiserver to become available..."
for i in $(seq 1 30); do
  if kubectl --kubeconfig=/root/.kube/config get nodes >/dev/null 2>&1; then
    break
  fi
  echo "Waiting for kube-apiserver... ($i/30)"
  sleep 10
done

echo "===== Installing Calico ====="

curl https://raw.githubusercontent.com/projectcalico/calico/v3.32.1/manifests/calico.yaml -O
kubectl --kubeconfig=/root/.kube/config apply -f calico.yaml

echo "Waiting for Calico pods to become ready..."
for i in $(seq 1 30); do
  if kubectl --kubeconfig=/root/.kube/config get pods -n kube-system | grep calico | grep Running >/dev/null 2>&1; then
    break
  fi
  echo "Waiting for Calico pods... ($i/30)"
  sleep 10
done

echo "===== Creating kubeadm join command ====="
JOIN_CMD=$(kubeadm token create --print-join-command)
if [[ $JOIN_CMD != *"--cri-socket="* ]]; then
  JOIN_CMD="$JOIN_CMD --cri-socket=unix:///var/run/crio/crio.sock"
fi
cat <<EOF >/tmp/kubeadm_join_command.sh
#!/bin/bash
$JOIN_CMD
EOF
chmod +x /tmp/kubeadm_join_command.sh
nohup python3 -m http.server 8080 --directory /tmp > /var/log/join-server.log 2>&1 &

echo ""
echo "Cluster initialized successfully."
echo ""
echo "Worker join command is available at: http://$MASTER_PRIVATE_IP:8080/kubeadm_join_command.sh"