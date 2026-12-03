REPO=blacktop/docker-ghidra
ORG=blacktop
NAME=ghidra
BUILD ?=$(shell cat LATEST)
LATEST ?=$(shell cat LATEST)

# Optional overrides, e.g.: make build GHIDRA_VERSION=12.3 GHIDRA_DATE=20270101 GHIDRA_SHA=<sha256>
# When unset, the defaults in the Dockerfile are used.
BUILD_ARGS = $(if $(GHIDRA_VERSION),--build-arg GHIDRA_VERSION=$(GHIDRA_VERSION)) \
             $(if $(GHIDRA_DATE),--build-arg GHIDRA_DATE=$(GHIDRA_DATE)) \
             $(if $(GHIDRA_SHA),--build-arg GHIDRA_SHA=$(GHIDRA_SHA))


all: build size test

build: ## Build docker image
	docker build $(BUILD_ARGS) -t $(ORG)/$(NAME):$(BUILD) $(BUILD)

build-alpine: ## Build alpine based docker image
	docker build $(BUILD_ARGS) -t $(ORG)/$(NAME):$(BUILD)-alpine alpine

build-beta: ## Build beta based docker image
	docker build -t $(ORG)/$(NAME):beta -f Dockerfile.beta .

build-pkg: ## Build pkg based docker image
	docker build -t $(ORG)/$(NAME):pkg -f Dockerfile.pkg .

build-bindiff: ## Build pkg based docker image
	docker build -t $(ORG)/$(NAME):bindiff -f Dockerfile.bindiff .

.PHONY: size
size: build ## Get built image size
ifeq "$(BUILD)" "$(LATEST)"
	sed -i.bu 's/docker%20image-.*-blue/docker%20image-$(shell docker images --format "{{.Size}}" $(ORG)/$(NAME):$(BUILD)| cut -d' ' -f1)-blue/' README.md
	sed -i.bu '/latest/ s/[0-9.]\{3,5\}MB/$(shell docker images --format "{{.Size}}" $(ORG)/$(NAME):$(BUILD))/' README.md
endif
	sed -i.bu '/$(BUILD)/ s/[0-9.]\{3,5\}MB/$(shell docker images --format "{{.Size}}" $(ORG)/$(NAME):$(BUILD))/' README.md

.PHONY: tags
tags:
	docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}" $(ORG)/$(NAME)

test: ## Test docker image
	echo "not implimented yet"

.PHONY: tar
tar: ## Export tar of docker image
	docker save $(ORG)/$(NAME):$(BUILD) -o $(NAME).tar

.PHONY: push
push: build ## Push docker image to docker registry
	@echo "===> Pushing $(ORG)/$(NAME):$(BUILD) to docker hub..."
	@docker push $(ORG)/$(NAME):$(BUILD)

.PHONY: run
run: stop-client ## Run ghidra client
	@docker run --init -it --name $(NAME) \
             --cpus="2" \
             --memory="4g" \
             -e MAXMEM=4G \
             -e DISPLAY=$$DISPLAY \
             -v /tmp/.X11-unix:/tmp/.X11-unix \
			 --link $(NAME)-server \
			 -v `pwd`:/samples \
             $(ORG)/$(NAME):$(BUILD)

.PHONY: server
server: stop-server ## Run ghidra server
	@docker run --init -d --name $(NAME)-server \
             --cpus="2" \
             --memory="4g" \
             -p 13100:13100 \
             -p 13101:13101 \
             -p 13102:13102 \
			 -e GHIDRA_USERS="root blackop" \
             $(ORG)/$(NAME):$(BUILD) server

.PHONY: ssh
ssh: ## SSH into docker image
	@docker run --init -it --rm --entrypoint=bash -e DISPLAY=$$DISPLAY -v /tmp/.X11-unix:/tmp/.X11-unix $(ORG)/$(NAME):$(BUILD)

.PHONY: stop-client
stop-client: ## Kill running client container
	@docker rm -f $(NAME) || true

.PHONY: stop-server
stop-server: ## Kill running server container
	@docker rm -f $(NAME)-server || true

.PHONY: stop-all
stop-all: ## Kill ALL running docker containers
	@docker-clean stop

clean: stop-all ## Clean docker image and stop all running containers
	docker rmi $(ORG)/$(NAME):$(BUILD) || true

# Absolutely awesome: http://marmelab.com/blog/2016/02/29/auto-documented-makefile.html
help:
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}'

.DEFAULT_GOAL := help