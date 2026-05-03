output "aks_cluster_name" {
  value       = azurerm_kubernetes_cluster.aks.name
  description = "Name of the AKS cluster"
}

output "aks_cluster_id" {
  value       = azurerm_kubernetes_cluster.aks.id
  description = "ID of the AKS cluster"
}

output "acr_login_server" {
  value       = azurerm_container_registry.acr.login_server
  description = "Login server of the Container Registry (use for docker push)"
}

output "acr_admin_username" {
  value       = azurerm_container_registry.acr.admin_username
  description = "Admin username for ACR login"
}

output "acr_admin_password" {
  value       = azurerm_container_registry.acr.admin_password
  sensitive   = true
  description = "Admin password for ACR login (sensitive value)"
}

output "acr_id" {
  value       = azurerm_container_registry.acr.id
  description = "ID of the Container Registry"
}

output "key_vault_id" {
  value       = azurerm_key_vault.kv.id
  description = "ID of the Key Vault (for secure secret storage)"
}

output "key_vault_name" {
  value       = azurerm_key_vault.kv.name
  description = "Name of the Key Vault"
}

output "log_analytics_workspace_id" {
  value       = azurerm_log_analytics_workspace.logs.id
  description = "ID of the Log Analytics Workspace (for logging and monitoring)"
}

output "log_analytics_workspace_name" {
  value       = azurerm_log_analytics_workspace.logs.name
  description = "Name of the Log Analytics Workspace"
}

output "resource_group_name" {
  value       = data.azurerm_resource_group.rg.name
  description = "Name of the resource group"
}

output "kubeconfig_command" {
  value       = "az aks get-credentials --resource-group ${data.azurerm_resource_group.rg.name} --name ${azurerm_kubernetes_cluster.aks.name}"
  description = "Command to configure kubectl access to AKS"
}

output "aks_identity_principal_id" {
  value       = azurerm_kubernetes_cluster.aks.identity[0].principal_id
  description = "Principal ID of AKS managed identity (used for RBAC)"
}
