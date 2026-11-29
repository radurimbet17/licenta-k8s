#!/usr/bin/env bash
set -euxo pipefail

NODE_IP="$1"
K8S_MINOR="v1.32"

# 1. Mapare /etc/hosts între noduri
cat <<EOF >> /etc/hosts
192.168.56.10 k8s-cp
192.168.56.11 k8s-w1
192.168.56.12 k8s-w2
EOF

# 2. Dezactivare swap
swapoff -a
sed -i -E '/^[^#].*swap/s/^/#/' /etc/fstab

# 3. Module kernel și sysctl pentru Kubernetes + eBPF
cat <<EOF > /etc/modules-load.d/k8s.conf
overlay
br_netfilter
EOF
modprobe overlay
modprobe br_netfilter

cat <<EOF > /etc/sysctl.d/k8s.conf
net.bridge.bridge-nf-call-iptables  = 1
net.bridge.bridge-nf-call-ip6tables = 1
net.ipv4.ip_forward                 = 1
EOF
sysctl --system

# 4. Instalare containerd și configurare SystemdCgroup
apt-get update
apt-get install -y apt-transport-https ca-certificates curl gpg containerd wireguard-tools

mkdir -p /etc/containerd
containerd config default > /etc/containerd/config.toml
sed -i 's/SystemdCgroup = false/SystemdCgroup = true/' /etc/containerd/config.toml
systemctl restart containerd
systemctl enable containerd

# 5. Instalare kubeadm, kubelet, kubectl
mkdir -p -m 755 /etc/apt/keyrings
curl -fsSL "https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/Release.key" \
  | gpg --dearmor -o /etc/apt/keyrings/kubernetes-apt-keyring.gpg

echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.gpg] https://pkgs.k8s.io/core:/stable:/${K8S_MINOR}/deb/ /" \
  > /etc/apt/sources.list.d/kubernetes.list

apt-get update
apt-get install -y kubelet kubeadm kubectl
apt-mark hold kubelet kubeadm kubectl

# 6. Fix VirtualBox: forțăm kubelet să anunțe IP-ul privat, nu NAT (10.0.2.15)
echo "KUBELET_EXTRA_ARGS=--node-ip=${NODE_IP}" > /etc/default/kubelet
systemctl daemon-reload
systemctl enable --now kubelet