# Initialize this node as the first Kubernetes control-plane node
def main [] {
    let host = (sys host).hostname
    ^kubeadm init --config $env.KUBEADM_INIT_CONFIG
    ^kubectl --kubeconfig=/etc/kubernetes/admin.conf label node $host node.kubernetes.io/exclude-from-external-load-balancers-
}
