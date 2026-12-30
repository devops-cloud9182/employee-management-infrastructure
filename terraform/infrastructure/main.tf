terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 4.0"
    }
  }

  backend "azurerm" {}
}

provider "azurerm" {
  features {}
}

data "azurerm_client_config" "current" {}

# Resource Group
resource "azurerm_resource_group" "main" {
  name     = "rg-employee-devsecops"
  location = "centralindia"

  tags = {
    project    = "EmployeeManagement"
    managed_by = "Terraform"
  }
}

# Azure Container Registry
resource "azurerm_container_registry" "main" {
  name                = "empdevsecops9182"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  sku                 = "Basic"
  admin_enabled       = false

  tags = {
    project    = "EmployeeManagement"
    managed_by = "Terraform"
  }
}


# Azure Kubernetes Service
resource "azurerm_kubernetes_cluster" "main" {
  name                = "aks-employee-devsecops"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  dns_prefix          = "employee-devsecops"

  default_node_pool {
    name       = "system"
    node_count = 2
    vm_size    = "Standard_D2s_v6"

    upgrade_settings {
    max_surge = "10%"
  }
  }
  oms_agent {
    log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
      msi_auth_for_monitoring_enabled = true
  }
  

  identity {
    type = "SystemAssigned"
  }

  tags = {
    project    = "EmployeeManagement"
    managed_by = "Terraform"
  }
}

# Allow AKS to pull images from ACR
resource "azurerm_role_assignment" "aks_acr_pull" {
  scope                = azurerm_container_registry.main.id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.main.kubelet_identity[0].object_id
}

# Log Analytics workspace for AKS monitoring
resource "azurerm_log_analytics_workspace" "main" {
  name                = "law-employee-devsecops"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30

  tags = {
    project    = "EmployeeManagement"
    managed_by = "Terraform"
  }
}

# Azure Key Vault
resource "azurerm_key_vault" "main" {
  name                = "kv-emp-devsecops-9182"
  location            = azurerm_resource_group.main.location
  resource_group_name = azurerm_resource_group.main.name
  tenant_id           = data.azurerm_client_config.current.tenant_id
  sku_name            = "standard"

  enable_rbac_authorization  = true
  soft_delete_retention_days = 7
  purge_protection_enabled   = true

  tags = {
    project    = "EmployeeManagement"
    managed_by = "Terraform"
  }
}

# Allow Azure DevOps pipeline to read Key Vault secrets
resource "azurerm_role_assignment" "pipeline_key_vault_secrets_user" {
  scope                = azurerm_key_vault.main.id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = data.azurerm_client_config.current.object_id
}