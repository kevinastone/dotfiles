# Join this node to the Kubernetes control plane using SOPS-managed PKI and join config
def main [] {
    let host = (sys host).hostname
    ^kubeadm join --config $env.KUBEADM_JOIN_CONFIG
    ^kubectl --kubeconfig=/etc/kubernetes/admin.conf label node $host node.kubernetes.io/exclude-from-external-load-balancers-
}
