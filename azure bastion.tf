# 1. Define the Azure Provider and target subscription
terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "d916b3cf-5974-4441-8d1b-3a86fabd1d40"
}

# 2. Create a Resource Group 
# Shifted to "East US 2" to bypass the 3 Public IP limit in East US
resource "azurerm_resource_group" "rg" {
  name     = "rg-bastion-prod-v2"
  location = "East US 2"
}

# 3. Create a Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-prod-v2"
  address_space       = ["10.0.0.0/16"]
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
}

# 4. Create the Dedicated Azure Bastion Subnet
resource "azurerm_subnet" "bastion_subnet" {
  name                 = "AzureBastionSubnet" # Absolute strict requirement
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/26"] # Minimum /26 size block required
}

# 5. Create a Public IP (Standard SKU and Static)
resource "azurerm_public_ip" "bastion_pip" {
  name                = "pip-bastion"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Static"
  sku                 = "Standard" # Bastion fails on Basic IP SKUs
}

# 6. Create the Azure Bastion Host
resource "azurerm_bastion_host" "bastion" {
  name                = "bastion-host"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  sku                 = "Basic"

  ip_configuration {
    name                 = "configuration"
    subnet_id            = azurerm_subnet.bastion_subnet.id
    public_ip_address_id = azurerm_public_ip.bastion_pip.id
  }
}

