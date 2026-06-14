# PROVEEDOR AWS
# Indica la región donde se crearán los recursos del laboratorio
provider "aws" {
  region = "us-east-1"
}

# CLAVE SSH
# Requisito examen: la instancia EC2 debe permitir acceso SSH
# Esta clave pública se sube a AWS para poder conectarnos después
resource "aws_key_pair" "deployer" {
  key_name   = "terraform-key-HBK"
  public_key = file("terraform-key.pub")
}

# VPC
# Requisito examen:
# Nombre: juegos-benyaagoub-vpc
# CIDR: 10.2.0.0/16
resource "aws_vpc" "juegos_vpc" {
  cidr_block = "10.2.0.0/16"

  tags = {
    Name = "juegos-benyaagoub-vpc"
  }
}

# SUBRED PÚBLICA
# Requisito examen:
# Nombre: juegos-benyaagoub-subred-publica
# CIDR: 10.2.1.0/24
# Debe tener IP pública
resource "aws_subnet" "juegos_publica" {
  vpc_id                  = aws_vpc.juegos_vpc.id
  cidr_block              = "10.2.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "juegos-benyaagoub-subred-publica"
  }
}

# INTERNET GATEWAY
# Requisito examen:
# Componente de red necesario para que la subred tenga acceso a Internet
resource "aws_internet_gateway" "juegos_igw" {
  vpc_id = aws_vpc.juegos_vpc.id

  tags = {
    Name = "juegos-benyaagoub-igw"
  }
}

# TABLA DE RUTAS
# Requisito examen:
# Tabla de encaminamiento con salida a Internet
resource "aws_route_table" "juegos_rt" {
  vpc_id = aws_vpc.juegos_vpc.id

  # RUTA HACIA INTERNET
  # Requisito examen:
  # Ruta 0.0.0.0/0 usando el Internet Gateway
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.juegos_igw.id
  }

  tags = {
    Name = "juegos-benyaagoub-route-table"
  }
}

# ASOCIACIÓN DE TABLA DE RUTAS
# Necesario para que la subred pública use la tabla de rutas anterior
resource "aws_route_table_association" "juegos_assoc" {
  subnet_id      = aws_subnet.juegos_publica.id
  route_table_id = aws_route_table.juegos_rt.id
}

# SECURITY GROUP
# Requisito examen:
# La instancia EC2 debe permitir acceso SSH por el puerto 22
resource "aws_security_group" "juegos_ssh" {
  name        = "juegos-benyaagoub-sg"
  description = "Permitir SSH para Juegos"
  vpc_id      = aws_vpc.juegos_vpc.id

  # PUERTO 22 SSH
  # Permite conectarse por SSH a la instancia
  ingress {
    description = "SSH puerto 22"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # PUERTO 80 HTTP
  # Necesario para acceder a la web de juegos desde el navegador
  ingress {
    description = "HTTP puerto 80"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # PUERTO 443 HTTPS
  # Necesario si la parte de juegos usa certificado SSL
  ingress {
    description = "HTTPS puerto 443"
    from_port   = 443
    to_port     = 443
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  # SALIDA A INTERNET
  # Permite que la instancia pueda salir a Internet
  egress {
    description = "Salida a Internet"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "juegos-benyaagoub-sg"
  }
}

# INSTANCIA EC2
# Requisito examen:
# Nombre: juegos-benyaagoub-web
# Debe desplegarse en la subred pública
# Debe tener IP pública
# Debe permitir acceso SSH
resource "aws_instance" "juegos_web" {
  ami           = "ami-0521cb2d60cfbb1a6"
  instance_type = "t2.micro"

  # Coloca la EC2 dentro de la subred pública 10.2.1.0/24
  subnet_id = aws_subnet.juegos_publica.id

  # Asocia la clave SSH subida a AWS
  key_name = aws_key_pair.deployer.key_name

  # Asocia el Security Group con SSH, HTTP y HTTPS abiertos
  vpc_security_group_ids = [
    aws_security_group.juegos_ssh.id
  ]

  tags = {
    Name = "juegos-benyaagoub-web"
  }
}

# OUTPUT
# Muestra la IP pública para conectarnos por SSH y usarla en Ansible
output "juegos_ip" {
  value = aws_instance.juegos_web.public_ip
}
