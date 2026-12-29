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