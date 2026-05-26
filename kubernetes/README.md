# Initial setup

1. Get the config file to local machine for manage the cluster from local machine

```bash
ssh -i /Users/kovaxs/.ssh/ansible -t <User>@<IP> "sudo cat /etc/rancher/k3s/k3s.yaml" > cluster-config.yaml
```

2. Edit the cluster-config.yaml with the right IP
3. `sh .env.sh` to export the config as env var
4. Check with `kubectl get nodes`

# Gitlab deploy

```bash
# 1 crea the namespace
kubectl create namespace gitlab
# 2 Deploy gitlab
helm upgrade gitlab gitlab/gitlab \
  -n gitlab \
  -f gitlab-values.yaml \
  --version "9.11.4" \
  --skip-crds \
  --timeout 600s
# 3 Check for daployment
kubeckubectl get pods -n gitlab -w
# 4 Get the admin password
kubeckubectl get secret gitlab-gitlab-initial-root-password -n gitlab -o jsonpath="{.data.password}" | base64 --decode; echo
```

5. log into the gitlab web with
   user: admin
   password: obtained in the step 4
