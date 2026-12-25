# Cow wisdom web server

A containerised version of [nyrahul/wisecow](https://github.com/nyrahul/wisecow), deployed on Kubernetes (k3d) with TLS and a GitHub Actions CI/CD pipeline.

## Result

![Deployment result](ScreenShot.png)
![Script output](ScreenShotScripts.png)

## Project structure

| Path | Purpose |
|---|---|
| `wisecow.sh` | Application source |
| `Dockerfile` | Container image, runs as a non-root user |
| `k8s/` | Deployment, Service and TLS Ingress |
| `.github/workflows/ci-cd.yaml` | Build, push and deploy pipeline |
| `scripts/system_health.sh` | System health monitoring script |
| `scripts/app_health_checker.py` | Application health checker |

## Run locally without containers

```bash
sudo apt install fortune-mod cowsay netcat-openbsd -y
export PATH="$PATH:/usr/games"
./wisecow.sh
```

Then open `http://localhost:4499`.

## Deploy on Kubernetes

Requires Docker, kubectl and k3d.

```bash
docker build -t wisecow:test .
k3d cluster create wisecow -p "80:80@loadbalancer" -p "443:443@loadbalancer"
k3d image import wisecow:test -c wisecow

openssl req -x509 -nodes -newkey rsa:2048 -days 365 -keyout tls.key -out tls.crt \
  -subj "/CN=wisecow.local" -addext "subjectAltName=DNS:wisecow.local"
kubectl create secret tls wisecow-tls --cert=tls.crt --key=tls.key

kubectl apply -f k8s/
kubectl set image deployment/wisecow wisecow=wisecow:test
kubectl rollout status deployment/wisecow

echo "127.0.0.1 wisecow.local" | sudo tee -a /etc/hosts
curl --cacert tls.crt https://wisecow.local
```

## CI/CD

Every push to `main`:

1. Builds the Docker image on a GitHub-hosted runner.
2. Pushes it to GitHub Container Registry, tagged with the commit SHA.
3. Deploys it to the cluster through a self-hosted runner.

## TLS

Traefik, the ingress controller included with k3d, terminates TLS using a self-signed certificate stored in the `wisecow-tls` secret. The private key is not committed to the repository.

## Scripts

```bash
./scripts/system_health.sh
python3 scripts/app_health_checker.py https://wisecow.local --cafile tls.crt
```

- **System health:** checks CPU, memory, disk and process count, and logs an alert when a threshold is exceeded.
- **App health checker:** reports `UP` or `DOWN` based on the HTTP status code.
