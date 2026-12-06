terraform {
  required_version = "~> 1.13.0"

  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "4.7.0"
    }
  }
}

provider "docker" {}

resource "docker_image" "nginx" {
  name = "nginx:1.28.0-alpine"
}

resource "docker_container" "catalogue" {
  name  = "hopla-catalogue"
  image = docker_image.nginx.image_id

  ports {
    internal = 80
    external = var.port
    ip       = "127.0.0.1"
  }

  upload {
    file    = "/usr/share/nginx/html/index.html"
    content = file("${path.module}/../../app/index.html")
  }
}
