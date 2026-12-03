SHELL:=/bin/bash
IMAGE?=rvben/killproxy:dev
PLATFORMS?=linux/386,linux/amd64,linux/arm/v6,linux/arm/v7,linux/arm64,linux/ppc64le,linux/s390x

.PHONY: buildx-check buildx-publish dockerhub-login

run.sh:
	set -o pipefail; curl --fail --silent --show-error --location https://raw.githubusercontent.com/monokal/docker-tinyproxy/master/run.sh | sed 's/sbin/bin/g' > $@.tmp
	mv $@.tmp $@

build: run.sh
	docker build -t ${IMAGE} .

buildx-check: run.sh
	docker buildx build --platform "$(PLATFORMS)" --output type=cacheonly .

dockerhub-login:
	@test -n "$$DOCKERHUB_TOKEN" || { echo "Set DOCKERHUB_TOKEN to a Docker Hub access token" >&2; exit 1; }
	@printf '%s\n' "$$DOCKERHUB_TOKEN" | docker login --username rvben --password-stdin

buildx-publish: run.sh
	docker buildx build --platform "$(PLATFORMS)" --push --tag rvben/killproxy:latest .

run: build
	docker run -d --rm --name killproxy-run --cap-add=NET_ADMIN --net=host ${IMAGE} 10.10.10.10 8888

run-interactive: build
	docker run -ti --rm --name killproxy-run --cap-add=NET_ADMIN --net=host ${IMAGE} 10.10.10.10 8888

exec:
	docker run -ti --rm ${IMAGE}

push-dev:
	docker push ${IMAGE}

push:
	docker tag ${IMAGE} rvben/killproxy:latest
	docker push rvben/killproxy:latest

cleantest:
	@docker stop alpine-test || true
	@docker stop tinyproxy-test || true
	@docker stop killproxy-test || true

test: cleantest
	docker run -d --rm --name alpine-test alpine sleep 294000
	docker run -d --rm --name tinyproxy-test dannydirect/tinyproxy ANY
	docker exec -t alpine-test apk add curl
	bash test.sh
