provider "aws" {
  region = "us-east-1"
}

variable "project_name" {
  default = "benyaagoub"
}

variable "project_name_2" {
  default = "benyaagoub-llibres"
}

# ACTIVIDAD 1
# Crear una instancia EC2 básica indicando AMI e instance_type
resource "aws_instance" "act1_basica" {
  ami           = "ami-0b75f821522bcff85"
  instance_type = "t2.micro"

  tags = {
    Name = "${var.project_name}-act1-basica"
  }
}

# ACTIVIDAD 2
# Subir clave SSH creada previamente con:
# ssh-keygen -t rsa -b 4096 -f terraform-key
resource "aws_key_pair" "ssh_key" {
  key_name   = "${var.project_name}-key"
  public_key = file("terraform-key.pub")
}

# ACTIVIDAD 2
# Security Group con puerto 22 abierto para SSH
resource "aws_security_group" "act2_sg_ssh" {
  name        = "${var.project_name}-act2-sg-ssh"
  description = "Permetre SSH"

  ingress {
    description = "SSH port 22"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Sortida a Internet"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-act2-sg-ssh"
  }
}

# ACTIVIDAD 2
# EC2 conectable por SSH usando la clave y el Security Group
resource "aws_instance" "act2_ssh" {
  ami             = "ami-0b75f821522bcff85"
  instance_type   = "t2.micro"
  key_name        = aws_key_pair.ssh_key.key_name
  security_groups = [aws_security_group.act2_sg_ssh.name]

  tags = {
    Name = "${var.project_name}-act2-ssh"
  }
}

# ACTIVIDADES 3 Y 6
# VPC propia usando variable project_name
resource "aws_vpc" "main_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = "${var.project_name}-vpc"
  }
}

# ACTIVIDADES 3 Y 6
# Subred pública dentro de la VPC
resource "aws_subnet" "public_subnet" {
  vpc_id                  = aws_vpc.main_vpc.id
  cidr_block              = "10.0.1.0/24"
  map_public_ip_on_launch = true

  tags = {
    Name = "${var.project_name}-subred-publica"
  }
}

# ACTIVIDADES 3 Y 6
# Internet Gateway para dar salida a Internet
resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.main_vpc.id

  tags = {
    Name = "${var.project_name}-igw"
  }
}

# ACTIVIDADES 3 Y 6
# Tabla de rutas con ruta 0.0.0.0/0 hacia el IGW
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.main_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.igw.id
  }

  tags = {
    Name = "${var.project_name}-route-table"
  }
}

# ACTIVIDADES 3 Y 6
# Asociación de la tabla de rutas con la subred pública
resource "aws_route_table_association" "public_assoc" {
  subnet_id      = aws_subnet.public_subnet.id
  route_table_id = aws_route_table.public_rt.id
}

# ACTIVIDADES 3 Y 6
# Security Group dentro de la VPC con SSH y HTTP
resource "aws_security_group" "web_sg" {
  name        = "${var.project_name}-sg-web"
  description = "Permetre SSH i HTTP"
  vpc_id      = aws_vpc.main_vpc.id

  ingress {
    description = "SSH port 22"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP port 80"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    description = "Sortida a Internet"
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "${var.project_name}-sg-web"
  }
}

# ACTIVIDAD 3
# EC2 dentro de la infraestructura propia con Apache instalado
resource "aws_instance" "web_instance" {
  ami                    = "ami-0b75f821522bcff85"
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name               = aws_key_pair.ssh_key.key_name

  user_data = <<-EOF
              #!/bin/bash
              apt update -y
              apt install apache2 -y
              systemctl enable apache2
              systemctl start apache2
              echo "<h1>Servidor web ${var.project_name}</h1>" > /var/www/html/index.html
              EOF

  tags = {
    Name = "${var.project_name}-web"
  }
}

# ACTIVIDAD 4
# Bucket S3 normal para subir objetos desde consola
resource "aws_s3_bucket" "act4_bucket" {
  bucket = "${var.project_name}-examen-act4-bucket-dades-2026"
}

# ACTIVIDAD 5
# Bucket S3 para web estática
resource "aws_s3_bucket" "act5_web_bucket" {
  bucket = "${var.project_name}-examen-act5-bucket-web-2026"
}

# ACTIVIDAD 5
# Configurar bucket como servidor web estático
resource "aws_s3_bucket_website_configuration" "act5_web_config" {
  bucket = aws_s3_bucket.act5_web_bucket.id

  index_document {
    suffix = "index.html"
  }
}

# ACTIVIDAD 5
# Permitir acceso público al bucket web
resource "aws_s3_bucket_public_access_block" "act5_public_access" {
  bucket = aws_s3_bucket.act5_web_bucket.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

# ACTIVIDAD 5
# Política pública para poder ver la web desde navegador
resource "aws_s3_bucket_policy" "act5_policy" {
  bucket     = aws_s3_bucket.act5_web_bucket.id
  depends_on = [aws_s3_bucket_public_access_block.act5_public_access]

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Effect    = "Allow"
        Principal = "*"
        Action    = "s3:GetObject"
        Resource  = "${aws_s3_bucket.act5_web_bucket.arn}/*"
      }
    ]
  })
}

# ACTIVIDAD 8
# EC2 para aplicación de libros
resource "aws_instance" "llibres_web" {
  ami                    = "ami-0b75f821522bcff85"
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name               = aws_key_pair.ssh_key.key_name

  tags = {
    Name = "${var.project_name_2}-web"
  }
}

# ACTIVIDAD 8
# EC2 para base de datos de libros
resource "aws_instance" "llibres_db" {
  ami                    = "ami-0b75f821522bcff85"
  instance_type          = "t2.micro"
  subnet_id              = aws_subnet.public_subnet.id
  vpc_security_group_ids = [aws_security_group.web_sg.id]
  key_name               = aws_key_pair.ssh_key.key_name

  tags = {
    Name = "${var.project_name_2}-db"
  }
}

# OUTPUTS
output "act1_ip" {
  value = aws_instance.act1_basica.public_ip
}

output "act2_ip" {
  value = aws_instance.act2_ssh.public_ip
}

output "web_ip" {
  value = aws_instance.web_instance.public_ip
}

output "llibres_web_ip" {
  value = aws_instance.llibres_web.public_ip
}

output "llibres_db_ip" {
  value = aws_instance.llibres_db.public_ip
}

output "s3_web_endpoint" {
  value = aws_s3_bucket_website_configuration.act5_web_config.website_endpoint
}
