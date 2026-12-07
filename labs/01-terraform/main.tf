terraform {
  required_version = "~> 1.13.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
    local = {
      source  = "hashicorp/local"
      version = "2.5.3"
    }
  }
}

provider "docker" {}

locals {
  nodes = {
    server = "hopla-server"
    agent  = "hopla-agent"
  }
}

resource "docker_network" "hopla" {
  name   = "hopla"
  driver = "bridge"
}

resource "docker_image" "node" {
  name = "hopla-k3s-node:${var.k3s_version}"

  build {
    context = "${path.module}/node"
    build_args = {
      K3S_VERSION = var.k3s_version
    }
  }

  triggers = {
    dockerfile = filesha256("${path.module}/node/Dockerfile")
    entrypoint = filesha256("${path.module}/node/start.sh")
  }
}

resource "docker_container" "node" {
  for_each = local.nodes

  name       = each.value
  hostname   = each.value
  image      = docker_image.node.image_id
  command    = [each.key]
  privileged = true
  restart    = "unless-stopped"

  networks_advanced {
    name = docker_network.hopla.name
  }

  dynamic "ports" {
    for_each = each.key == "server" ? [var.api_port] : []
    content {
      internal = 6443
      external = ports.value
      ip       = "127.0.0.1"
    }
  }
}

resource "local_file" "inventory" {
  filename        = "${path.module}/inventory.ini"
  file_permission = "0644"
  content = templatefile("${path.module}/templates/inventory.ini.tftpl", {
    nodes    = { for role, node in docker_container.node : role => node.name }
    api_port = var.api_port
  })
}
