output "public_ip" {
  description = "Public IP address of the VS Code server"
  value       = aws_instance.vscode_server.public_ip
}

output "vscode_url" {
  description = "URL to access VS Code server"
  value       = "http://${aws_instance.vscode_server.public_ip}:8080"
}
