# Configure the AWS Provider
provider "aws" {
  region     = var.aws_region
  access_key = var.aws_access_key
  secret_key = var.aws_secret_key
}

# Get the latest Ubuntu AMI
data "aws_ami" "ubuntu" {
  most_recent = true

  filter {
    name   = "name"
    values = ["ubuntu/images/hvm-ssd/ubuntu-jammy-22.04-amd64-server-*"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }

  owners = ["099720109477"] # Canonical
}

# Create SSH key pair
resource "aws_key_pair" "deployer" {
  key_name   = "openvpn-key"
  public_key = file(var.ssh_public_key_path)
}

# Create security group
resource "aws_security_group" "openvpn_sg" {
  name        = "openvpn-sg"
  description = "Allow SSH and HTTP traffic"

  ingress {
    description = "SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description = "HTTP"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

# Create EC2 instance
resource "aws_instance" "openvpn" {
  ami                    = data.aws_ami.ubuntu.id
  instance_type          = "t2.micro"
  key_name               = aws_key_pair.deployer.key_name
  vpc_security_group_ids = [aws_security_group.openvpn_sg.id]

  tags = {
    Name = "OpenVpn-Server"
  }

  provisioner "remote-exec" {
    inline = [
      "sudo apt update",
      "sudo apt install -y docker.io"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file(var.private_key_path)
      host        = self.public_ip
    }
  }
}


resource "aws_eip" "openvpn_ip" {
  instance = aws_instance.openvpn.id
}

output "openvpn_ip" {
  value = aws_eip.openvpn_ip.public_ip
}

resource "local_file" "ansible_inventory" {
  content  = templatefile("${path.module}/ansible_inventory.tmpl", {
    ip = aws_eip.openvpn_ip.public_ip
  })
  filename = "${path.module}/../ansible/inventory.ini"
}

# modules network
module "network" {
  source        = "./modules/network"
  project       = "openvpn_project"
  vpc_cidr      = "10.0.0.0/16"
  public_subnets = ["10.0.1.0/24", "10.0.2.0/24"]
  azs           = ["us-east-1a", "us-east-1b"]
}

resource "null_resource" "provision_openvpn" {
  depends_on = [local_file.ansible_inventory]

  provisioner "local-exec" {
    command = <<EOT
      ANSIBLE_CONFIG=../ansible/ansible.cfg \
      ansible-playbook -u ubuntu -i ../ansible/inventory.ini \
      --private-key ~/.ssh/id_rsa ../ansible/openvpn_server.yml
    EOT
  }
}



