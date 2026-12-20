# Where the container's logs go (CloudWatch)
resource "aws_cloudwatch_log_group" "app" {
  name              = "/ecs/chiller-monitor"
  retention_in_days = 7
}

# Permission for ECS to pull the image and write logs
resource "aws_iam_role" "task_execution" {
  name = "chiller-task-execution-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRole"
      Principal = { Service = "ecs-tasks.amazonaws.com" }
    }]
  })
}

resource "aws_iam_role_policy_attachment" "task_execution" {
  role       = aws_iam_role.task_execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# The group that runs our containers
resource "aws_ecs_cluster" "main" {
  name = "chiller-cluster"
}

# The recipe: which image, how much CPU/memory, where logs go
resource "aws_ecs_task_definition" "app" {
  family                   = "chiller-monitor"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 256
  memory                   = 512
  execution_role_arn       = aws_iam_role.task_execution.arn

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64"
  }

  container_definitions = jsonencode([{
    name         = "app"
    image        = "${aws_ecr_repository.app.repository_url}:latest"
    essential    = true
    portMappings = [{ containerPort = 8000, protocol = "tcp" }]
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        "awslogs-group"         = aws_cloudwatch_log_group.app.name
        "awslogs-region"        = "ap-southeast-1"
        "awslogs-stream-prefix" = "app"
      }
    }
  }])
}

# The manager: keeps 1 copy of the task running
resource "aws_ecs_service" "app" {
  name            = "chiller-service"
  cluster         = aws_ecs_cluster.main.id
  task_definition = aws_ecs_task_definition.app.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = [aws_subnet.public.id]
    security_groups  = [aws_security_group.app.id]
    assign_public_ip = true # no NAT gateway, so the task needs its own public IP to pull the image
  }
}
