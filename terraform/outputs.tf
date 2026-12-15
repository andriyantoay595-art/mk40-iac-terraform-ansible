output "vm_public_ip" {
  description = "Alamat server target (lokal)"
  value       = "127.0.0.1"
}

output "ssh_connection_command" {
  value = "ssh -i ~/.ssh/mk40_iac_key -p ${var.ssh_port} ubuntu@127.0.0.1"
}

resource "local_file" "ansible_inventory" {
  content    = <<-EOT
    [target_servers]
    127.0.0.1 ansible_port=${var.ssh_port} ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/mk40_iac_key
  EOT
  filename   = "${path.module}/../ansible/inventory.ini"
  depends_on = [docker_container.server]
}
