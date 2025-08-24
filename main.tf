

# 1. Resource Group
resource "azurerm_resource_group" "rg" {
  name     = "rg-sqlserver-demo"
  location = "East US"
}

# 2. Virtual Network
resource "azurerm_virtual_network" "vnet" {
  name                = "vnet-sqlserver"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  address_space       = ["10.0.0.0/16"]
}

# 3. Subnet
resource "azurerm_subnet" "subnet" {
  name                 = "subnet-sqlserver"
  resource_group_name  = azurerm_resource_group.rg.name
  virtual_network_name = azurerm_virtual_network.vnet.name
  address_prefixes     = ["10.0.1.0/24"]
}

# 4. Public IP
resource "azurerm_public_ip" "pip" {
  name                = "pip-sqlserver"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name
  allocation_method   = "Dynamic"
}

# 5. Network Interface
resource "azurerm_network_interface" "nic" {
  name                = "nic-sqlserver"
  location            = azurerm_resource_group.rg.location
  resource_group_name = azurerm_resource_group.rg.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.subnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.pip.id
  }
}

# 6. Windows VM with SQL Server 2019 Developer
resource "azurerm_windows_virtual_machine" "vm" {
  name                = "sqlserver-vm"
  resource_group_name = azurerm_resource_group.rg.name
  location            = azurerm_resource_group.rg.location
  size                = "Standard_D4s_v3"
  admin_username      = "azureuser"
  admin_password      = "P@ssw0rd12345!"
  network_interface_ids = [
    azurerm_network_interface.nic.id,
  ]

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "microsoftsqlserver"
    offer     = "sql2019-ws2019"
    sku       = "sqldev"
    version   = "latest"
  }

  computer_name = "sqlvm"
}

# 7. Install SSMS via Custom Script Extension
resource "azurerm_virtual_machine_extension" "ssms_install" {
  name                 = "install-ssms"
  virtual_machine_id   = azurerm_windows_virtual_machine.vm.id
  publisher            = "Microsoft.Compute"
  type                 = "CustomScriptExtension"
  type_handler_version = "1.10"

  settings = <<SETTINGS
    {
        "commandToExecute": "powershell -ExecutionPolicy Unrestricted -Command \"Invoke-WebRequest -Uri https://aka.ms/ssmsfullsetup -OutFile C:\\ssms.exe; Start-Process C:\\ssms.exe -ArgumentList '/install','/quiet','/norestart' -Wait\""
    }
  SETTINGS
}
