# PROVEEDOR AWS
# Indica la región donde se crearán los recursos del laboratorio
provider "aws" {
  region = "us-east-1"
}

# CLAVE SSH
# Requisito examen: la instancia EC2 debe permitir acceso SSH
# Esta clave pública se sube a AWS para poder conectarnos después
resource "aws_key_pair" "deployer" {
  key_name   = "terraform-key-benyaagoub"
  public_key = file("terraform-key.pub")
}

# VPC
# Requisito examen:
# Nombre: cursos-benyaagoub-vpc
# CIDR: 10.1.0.0/16
resource "aws_vpc" "cursos_vpc" {
  cidr_block = "10.1.0.0/16"

  tags = {
    Name = "cursos-benyaagoub-vpc"
  }
}

# SUBRED PÚBLICA
# Requisito examen:
# Nombre: cursos-benyaagoub-subred-publica
# CIDR: 10.1.1.0/24
# Debe tener IP pública
resource "aws_subnet" "cursos_publica" {
  vpc_id                  = aws_vpc.cursos_vpc.id
  cidr_block              = "10.1.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "cursos-benyaagoub-subred-publica"
  }
}

# INTERNET GATEWAY
# Requisito examen:
# Componente de red necesario para que la subred tenga acceso a Internet
resource "aws_internet_gateway" "cursos_igw" {
  vpc_id = aws_vpc.cursos_vpc.id

  tags = {
    Name = "cursos-benyaagoub-igw"
  }
}

# TABLA DE RUTAS
# Requisito examen:
# Tabla de encaminamiento con salida a Internet
resource "aws_route_table" "cursos_rt" {
  vpc_id = aws_vpc.cursos_vpc.id

  # RUTA HACIA INTERNET
  # Requisito examen:
  # Ruta 0.0.0.0/0 usando el Internet Gateway
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.cursos_igw.id
  }

  tags = {
    Name = "cursos-benyaagoub-route-table"
  }
}

# ASOCIACIÓN DE TABLA DE RUTAS
# Necesario para que la subred pública use la tabla de rutas anterior
resource "aws_route_table_association" "cursos_assoc" {
  subnet_id      = aws_subnet.cursos_publica.id
  route_table_id = aws_route_table.cursos_rt.id
}

# SECURITY GROUP
# Requisito examen:
# La instancia EC2 debe permitir acceso SSH por el puerto 22
resource "aws_security_group" "cursos_ssh" {
  name        = "cursos-benyaagoub-sg"
  description = "Permitir SSH para Cursos"
  vpc_id      = aws_vpc.cursos_vpc.id

  # PUERTO 22 SSH
  # Permite conectarse por SSH a la instancia
  ingress {
    description = "SSH puerto 22"
    from_port   = 22
    to_port     = 22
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
    Name = "cursos-benyaagoub-sg"
  }
}

# INSTANCIA EC2
# Requisito examen:
# Nombre: cursos-benyaagoub-web
# Debe desplegarse en la subred pública
# Debe tener IP pública
# Debe permitir acceso SSH
# Sistema operativo recomendado: Debian
resource "aws_instance" "cursos_web" {
  ami           = "ami-0521cb2d60cfbb1a6"
  instance_type = "t2.micro"

  # Coloca la EC2 dentro de la subred pública 10.1.1.0/24
  subnet_id = aws_subnet.cursos_publica.id

  # Asocia la clave SSH subida a AWS
  key_name = aws_key_pair.deployer.key_name

  # Asocia el Security Group con puerto 22 abierto
  vpc_security_group_ids = [
    aws_security_group.cursos_ssh.id
  ]

  tags = {
    Name = "cursos-benyaagoub-web"
  }
}

# OUTPUT
# Muestra la IP pública para conectarnos por SSH y usarla en Ansible
output "cursos_ip" {
  value = aws_instance.cursos_web.public_ip
}
