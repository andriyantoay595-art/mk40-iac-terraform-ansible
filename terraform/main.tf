# Jaringan virtual terisolasi (pengganti VCN)
resource "docker_network" "devops_net" {
  name = "net-mk40-${var.student_identifier}"
}

# Image server Ubuntu 24.04 dengan systemd dan SSH
resource "docker_image" "server" {
  name = "mk40-server:24.04"
  build {
    context = "${path.module}/image"
  }
  triggers = {
    dockerfile = filesha1("${path.module}/image/Dockerfile")
  }
}

# Disk untuk Docker di dalam server
resource "docker_volume" "docker_data" {
  name = "mk40-docker-${var.student_identifier}"
}

resource "docker_volume" "containerd_data" {
  name = "mk40-containerd-${var.student_identifier}"
}

# Server target (pengganti VM). Hanya port SSH dan aplikasi yang dibuka
resource "docker_container" "server" {
  name       = "vm-mk40-${var.student_identifier}"
  hostname   = "vm-mk40"
  image      = docker_image.server.image_id
  privileged = true
  restart    = "unless-stopped"
  tmpfs      = { "/run" = "", "/run/lock" = "" }

  networks_advanced {
    name = docker_network.devops_net.name
  }

  ports {
    internal = 22
    external = var.ssh_port
    ip       = "127.0.0.1"
  }

  ports {
    internal = 8080
    external = var.app_port
    ip       = "127.0.0.1"
  }

  volumes {
    volume_name    = docker_volume.docker_data.name
    container_path = "/var/lib/docker"
  }

  volumes {
    volume_name    = docker_volume.containerd_data.name
    container_path = "/var/lib/containerd"
  }

  upload {
    file    = "/home/ubuntu/.ssh/authorized_keys"
    content = file(pathexpand(var.ssh_public_key_path))
  }
}
