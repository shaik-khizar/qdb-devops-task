terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.0"
    }
  }
}

provider "azurerm" {
  features {}
  skip_provider_registration = true
}

# Kubernetes provider configuration
provider "kubernetes" {
  host                   = azurerm_kubernetes_cluster.aks.kube_config[0].host
  client_certificate     = base64decode(azurerm_kubernetes_cluster.aks.kube_config[0].client_certificate)
  client_key             = base64decode(azurerm_kubernetes_cluster.aks.kube_config[0].client_key)
  cluster_ca_certificate = base64decode(azurerm_kubernetes_cluster.aks.kube_config[0].cluster_ca_certificate)
}

data "azurerm_client_config" "current" {}

data "azurerm_resource_group" "rg" {
  name = "qdb-devops-rg"
}

resource "random_string" "unique" {
  length  = 4
  special = false
  upper   = false
}

# ============================================
# 1. LOGGING & MONITORING - Log Analytics Workspace
# ============================================
resource "azurerm_log_analytics_workspace" "logs" {
  name                = "qdb-logs-${random_string.unique.result}"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = {
    environment = "production"
    component   = "logging"
  }
}

# ============================================
# 2. AZURE CONTAINER REGISTRY (ACR) - For Containerized Workloads
# ============================================
resource "azurerm_container_registry" "acr" {
  name                = "qdbacr${random_string.unique.result}"
  resource_group_name = data.azurerm_resource_group.rg.name
  location            = data.azurerm_resource_group.rg.location
  sku                 = "Basic"
  admin_enabled       = true

  tags = {
    environment = "production"
    component   = "container-registry"
  }
}

# ============================================
# 3. AZURE KUBERNETES SERVICE (AKS) - Runs Containerized Workloads
# ============================================
resource "azurerm_kubernetes_cluster" "aks" {
  name                = "qdb-devops-aks"
  location            = data.azurerm_resource_group.rg.location
  resource_group_name = data.azurerm_resource_group.rg.name
  dns_prefix          = "qdbdevopsaks"
  kubernetes_version  = "1.34.6"

  # Default node pool configuration
  default_node_pool {
    name            = "default"
    node_count      = 2
    vm_size         = "Standard_D2s_v3"
    os_disk_size_gb = 30
    
    tags = {
      environment = "production"
      component   = "node-pool"
    }
  }

  # System-assigned managed identity for security
  identity {
    type = "SystemAssigned"
  }

  # Network configuration
  network_profile {
    network_plugin = "azure"
    service_cidr   = "10.0.0.0/16"
    dns_service_ip = "10.0.0.10"
  }

    # Keep OIDC issuer enabled (required by Azure)
  oidc_issuer_enabled       = true
  open_service_mesh_enabled = false


  tags = {
    environment = "production"
    component   = "kubernetes"
  }

  depends_on = [azurerm_log_analytics_workspace.logs]
}

# ============================================
# 4. MONITORING - Container Insights (Logging & Monitoring)
# ============================================
resource "azurerm_monitor_diagnostic_setting" "aks_diagnostics" {
  name               = "qdb-aks-diagnostics"
  target_resource_id = azurerm_kubernetes_cluster.aks.id
  log_analytics_workspace_id = azurerm_log_analytics_workspace.logs.id

  enabled_log {
    category = "kube-apiserver"
  }

  enabled_log {
    category = "kube-controller-manager"
  }

  enabled_log {
    category = "kube-scheduler"
  }

  metric {
    category = "AllMetrics"
  }
}

# ============================================
# 5. SECURE STORAGE - Azure Key Vault
# ============================================
resource "azurerm_key_vault" "kv" {
  name                        = "qdbkv${random_string.unique.result}"
  location                    = data.azurerm_resource_group.rg.location
  resource_group_name         = data.azurerm_resource_group.rg.name
  tenant_id                   = data.azurerm_client_config.current.tenant_id
  sku_name                    = "standard"
  enabled_for_disk_encryption = true
  enabled_for_deployment      = true
  soft_delete_retention_days  = 7
  purge_protection_enabled    = false

  tags = {
    environment = "production"
    component   = "secrets"
  }
}

# ============================================
# Key Vault Access Policy for Current User
# ============================================
resource "azurerm_key_vault_access_policy" "current_user" {
  key_vault_id = azurerm_key_vault.kv.id
  tenant_id    = data.azurerm_client_config.current.tenant_id
  object_id    = data.azurerm_client_config.current.object_id

  secret_permissions = [
    "Get", "List", "Set", "Delete", "Purge"
  ]
}

# ============================================
# 6. GRANT AKS ACCESS TO KEY VAULT
# ============================================
resource "azurerm_role_assignment" "aks_kv_access" {
  scope              = azurerm_key_vault.kv.id
  role_definition_name = "Key Vault Administrator"
  principal_id       = azurerm_kubernetes_cluster.aks.identity[0].principal_id
}

# ============================================
# 7. SAMPLE SECRETS - For Application Use
# ============================================
variable "db_password" {
  description = "Database password"
  type        = string
  sensitive   = true
}

resource "azurerm_key_vault_secret" "db_password" {
  name         = "db-password"
  value        = var.db_password
  key_vault_id = azurerm_key_vault.kv.id

  tags = {
    environment = "production"
    secret_type = "database"
  }

  depends_on = [azurerm_key_vault_access_policy.current_user]
}

resource "azurerm_key_vault_secret" "api_key" {
  name         = "api-key"
  value        = "qdb-api-key-${random_string.unique.result}"
  key_vault_id = azurerm_key_vault.kv.id

  tags = {
    environment = "production"
    secret_type = "api"
  }

  depends_on = [azurerm_key_vault_access_policy.current_user]
}

# ============================================
# 8. GRANT ACR ACCESS TO AKS (Important!)
# ============================================
resource "azurerm_role_assignment" "aks_acr_access" {
  scope              = azurerm_container_registry.acr.id
  role_definition_name = "AcrPull"
  principal_id       = azurerm_kubernetes_cluster.aks.identity[0].principal_id
}
