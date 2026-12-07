# Lab 3. Continuous Integration with GitHub Actions

[![Lab 3 CI](https://github.com/bury7/DevOps_Labs/actions/workflows/sample-ci.yml/badge.svg)](https://github.com/bury7/DevOps_Labs/actions/workflows/sample-ci.yml) [![Docker Hub](https://img.shields.io/badge/Docker%20Hub-bury7%2Fdevops--lab--3-2496ED?logo=docker&logoColor=white)](https://hub.docker.com/repository/docker/bury7/devops-lab-3)

A small Flask service with a CI pipeline that tests every change and publishes a Docker image to Docker Hub.

## Goal

Learn to build a CI pipeline with GitHub Actions for a Python web project: run the tests on every push, build a Docker image and publish it on Docker Hub.

## Tasks

1. Analyse the repository https://github.com/dandrushko/python-lab, its `Dockerfile` and `.github/workflows/sample-ci.yml`.
2. Create for your own Python project a `Dockerfile`, a `requirements.txt` and a workflow `.github/workflows/sample-ci.yml`.
3. Create a Docker Hub personal access token and the repository secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`.
4. Push and check that the CI run succeeds and the image is uploaded to Docker Hub.
5. Optional: pull the image and run it with `docker run -p 5000:5000 <image name>`.

## Project structure

| File | Purpose |
|---|---|
| [app.py](app.py) | Flask service: `/` (endpoint list), `/health` (status), `/info` (host name, Python version, process id, uptime) |
| [tests/test_app.py](tests/test_app.py) | pytest tests for every endpoint |
| [requirements.txt](requirements.txt) | Application dependencies: Flask, gunicorn |
| [requirements-dev.txt](requirements-dev.txt) | Plus pytest for the tests |
| [Dockerfile](Dockerfile) | `python:3.12-slim`, dependencies layer before the code, gunicorn on port 5000, non-root user |
| [.dockerignore](.dockerignore) | Keeps tests and caches out of the image |
| [evidence/ci-run.txt](evidence/ci-run.txt) | The successful GitHub Actions run and the pushed image tags |
| [evidence/local-run.txt](evidence/local-run.txt) | Local check: `pytest`, `docker build`, `docker run`, answers of every endpoint, the user inside the container |
| [../.github/workflows/sample-ci.yml](../.github/workflows/sample-ci.yml) | The CI pipeline (GitHub reads workflows only from the repository root) |

## Progress

### Task 1. Reference repository

The reference `Dockerfile` copies `requirements.txt` first and installs the dependencies, then copies the code, so the dependency layer is cached between builds. Its workflow has a test job and a job that logs in to Docker Hub with secrets and runs `docker/build-push-action`. The same structure is used here.

### Task 2. Dockerfile, requirements and workflow

The workflow `sample-ci.yml`:

- runs on a push to `main`, on pull requests and manually (`workflow_dispatch`), only when `lab_3/` or the workflow changes;
- job `test`: checkout, Python 3.12 with pip cache, install `requirements-dev.txt`, `pytest`;
- job `build-and-push` (only after `test` succeeds): Docker Hub login, Buildx, build from `lab_3/` and push as `<DOCKERHUB_USERNAME>/devops-lab-3` with the tags `latest` and the commit SHA. On pull requests the image is only built.

Local check:

```bash
cd lab_3
python3 -m venv .venv && . .venv/bin/activate
pip install -r requirements-dev.txt
pytest                        # 4 passed
docker build -t devops-lab-3 .
docker run -p 5000:5000 devops-lab-3
curl http://127.0.0.1:5000/health   # {"status":"ok"}
```

### Task 3. Secrets

A Docker Hub access token with Read & Write access is created in Account settings → Personal access tokens. In the GitHub repository, Settings → Secrets and variables → Actions gets two secrets: `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN`. No password is stored in the YAML.

### Task 4. CI run

After `git push` the Actions tab shows the run: `test` and then `build-and-push` are green, and the image `devops-lab-3` with the tags `latest` and the commit SHA appears on Docker Hub. The image is published at [hub.docker.com/repository/docker/bury7/devops-lab-3](https://hub.docker.com/repository/docker/bury7/devops-lab-3). The run is saved in [ci-run.txt](evidence/ci-run.txt): [Actions run 47788271681](https://github.com/bury7/DevOps_Labs/actions/runs/47788271681).

### Task 5. Running the published image

```bash
docker run -p 5000:5000 bury7/devops-lab-3
curl http://127.0.0.1:5000/info
```

## Differences from the task

- The task names a dependency file `requirements.txt`; test dependencies are kept separately in `requirements-dev.txt`, so they do not get into the image.
- The workflow lives in the repository root (`.github/workflows/sample-ci.yml`), because GitHub reads workflows only from there, and runs only when `lab_3/` or the workflow changes.
- Compared with the reference repository, the image runs gunicorn as a non-root user, a pull request only builds the image without pushing it, and the image gets two tags: `latest` and the commit SHA.

## Conclusions

The pipeline tests every change and publishes a ready-to-run image only when the tests pass. Splitting the work into two jobs with `needs` stops a broken build before it reaches Docker Hub, secrets keep the credentials out of the code, and the dependency layer in the Dockerfile makes repeated builds fast. The container runs as a non-root user.
