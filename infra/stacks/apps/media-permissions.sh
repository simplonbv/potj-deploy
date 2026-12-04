#!/usr/bin/env bash
# Make the uploads volume (File Storage) writable for the web pods.
#
# The Scaleway File Storage CSI driver has fsGroupPolicy
# ReadWriteOnceWithFSType, so Kubernetes does not apply the pods' fsGroup to
# a ReadWriteMany volume: a new file system's root stays root:root 0755 and
# UID 999 cannot write to it. The potj namespace enforces the restricted Pod
# Security Standard (no root containers), so the chown runs in a short-lived
# namespace of its own, through a second, static PersistentVolume for the
# same file system (reclaim policy Retain: deleting it leaves the data).
#
# It runs before the app release (infra/stacks/apps), so the web pods find
# the volume writable from their first start. The storage class binds only
# when a pod uses the claim (WaitForFirstConsumer), so a short-lived pod in
# the namespace, compliant with the restricted standard, does that first.
#
# Usage: media-permissions.sh <namespace> <pvc> <uid>   (KUBECONFIG set)
set -euo pipefail

ns="$1" pvc="$2" uid="$3"
init_ns="${ns}-storage-init"
pv_name="${ns}-${pvc}-init"

bind_pod="${pvc}-bind"
phase() { kubectl -n "${ns}" get pvc "${pvc}" -o jsonpath='{.status.phase}'; }

if [ "$(phase)" != Bound ]; then
  kubectl -n "${ns}" delete pod "${bind_pod}" --ignore-not-found --wait=true >/dev/null
  kubectl -n "${ns}" apply -f - >/dev/null <<YAML
apiVersion: v1
kind: Pod
metadata: {name: ${bind_pod}}
spec:
  restartPolicy: Never
  automountServiceAccountToken: false
  securityContext:
    runAsNonRoot: true
    runAsUser: ${uid}
    runAsGroup: ${uid}
    seccompProfile: {type: RuntimeDefault}
  containers:
    - name: bind
      image: docker.io/library/busybox:1.37
      command: ["true"]
      securityContext:
        allowPrivilegeEscalation: false
        capabilities: {drop: [ALL]}
      resources:
        requests: {cpu: 10m, memory: 16Mi}
        limits: {memory: 16Mi}
      volumeMounts: [{name: data, mountPath: /data}]
  volumes: [{name: data, persistentVolumeClaim: {claimName: ${pvc}}}]
YAML
fi
for _ in $(seq 1 60); do
  [ "$(phase)" = Bound ] && break
  sleep 10
done
kubectl -n "${ns}" delete pod "${bind_pod}" --ignore-not-found --wait=false >/dev/null
pv="$(kubectl -n "${ns}" get pvc "${pvc}" -o jsonpath='{.spec.volumeName}')"
[ -n "${pv}" ] || { echo "PVC ${ns}/${pvc} is not bound" >&2; exit 1; }
handle="$(kubectl get pv "${pv}" -o jsonpath='{.spec.csi.volumeHandle}')"
size="$(kubectl get pv "${pv}" -o jsonpath='{.spec.capacity.storage}')"

cleanup() {
  kubectl delete namespace "${init_ns}" --ignore-not-found --wait=true >/dev/null
  kubectl delete pv "${pv_name}" --ignore-not-found >/dev/null
}
trap cleanup EXIT
cleanup

kubectl apply -f - >/dev/null <<YAML
apiVersion: v1
kind: Namespace
metadata:
  name: ${init_ns}
  labels: {pod-security.kubernetes.io/enforce: baseline}
---
apiVersion: v1
kind: PersistentVolume
metadata: {name: ${pv_name}}
spec:
  capacity: {storage: ${size}}
  accessModes: [ReadWriteMany]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: ""
  claimRef: {namespace: ${init_ns}, name: media}
  csi: {driver: filestorage.csi.scaleway.com, volumeHandle: ${handle}}
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: {name: media, namespace: ${init_ns}}
spec:
  accessModes: [ReadWriteMany]
  storageClassName: ""
  volumeName: ${pv_name}
  resources: {requests: {storage: ${size}}}
---
apiVersion: batch/v1
kind: Job
metadata: {name: chown, namespace: ${init_ns}}
spec:
  backoffLimit: 2
  template:
    spec:
      restartPolicy: Never
      containers:
        - name: chown
          image: docker.io/library/busybox:1.37
          command: [sh, -c, "chown ${uid}:${uid} /data && chmod 0775 /data && ls -lnd /data"]
          securityContext:
            runAsUser: 0
            allowPrivilegeEscalation: false
            capabilities: {drop: [ALL], add: [CHOWN, FOWNER]}
          volumeMounts: [{name: data, mountPath: /data}]
      volumes: [{name: data, persistentVolumeClaim: {claimName: media}}]
YAML

kubectl -n "${init_ns}" wait --for=condition=complete job/chown --timeout=5m
kubectl -n "${init_ns}" logs job/chown
