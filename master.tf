resource "aws_instance" "master" {
  ami                    = var.ami_id
  instance_type          = "m7i-flex.large"
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.k8s.id]
  key_name               = var.key_name
  user_data              = file("${path.module}/userdata/master.sh")
  root_block_device { volume_size = 25 }
  tags = { Name = "k8s-master" }
}
