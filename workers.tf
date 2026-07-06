resource "aws_instance" "worker" {
  count                  = 3
  ami                    = var.ami_id
  instance_type          = "t3.micro"
  subnet_id              = aws_subnet.public.id
  vpc_security_group_ids = [aws_security_group.k8s.id]
  key_name               = var.key_name
  user_data              = templatefile("${path.module}/userdata/worker.sh", { master_private_ip = aws_instance.master.private_ip })
  root_block_device { volume_size = 15 }
  tags = { Name = "k8s-worker-${count.index + 1}" }
}
