resource "aws_lb" "app" {
  name               = local.name
  load_balancer_type = "application"
  internal           = false
  security_groups    = [aws_security_group.alb.id]
  subnets            = aws_subnet.public[*].id
}

# GET /api/courses is permitAll in SecurityConfig. spring-boot-starter-actuator
# is not in pom.xml, so /actuator/health is not used as the ALB check.
resource "aws_lb_target_group" "app" {
  name        = local.name
  port        = var.container_port
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = aws_vpc.this.id

  health_check {
    enabled             = true
    path                = "/api/courses"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 10
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  deregistration_delay = 30
}

resource "aws_lb_listener" "http_forward" {
  count = local.redirect_http ? 0 : 1

  load_balancer_arn = aws_lb.app.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

resource "aws_lb_listener" "http_redirect" {
  count = local.redirect_http ? 1 : 0

  load_balancer_arn = aws_lb.app.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"

    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }
}

resource "aws_lb_listener" "https" {
  count = local.enable_https ? 1 : 0

  load_balancer_arn = aws_lb.app.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-Res-PQ-2025-09"
  certificate_arn   = local.acm_certificate_arn

  # With api_domain_name set, only that host reaches the app (aws_lb_listener_rule.api)
  # and anything else gets a 503.
  dynamic "default_action" {
    for_each = local.api_domain_name != "" ? [1] : []
    content {
      type = "fixed-response"

      fixed_response {
        content_type = "text/plain"
        status_code  = "503"
      }
    }
  }

  dynamic "default_action" {
    for_each = local.api_domain_name == "" ? [1] : []
    content {
      type             = "forward"
      target_group_arn = aws_lb_target_group.app.arn
    }
  }
}

resource "aws_lb_listener_rule" "api" {
  count = local.enable_https && local.api_domain_name != "" ? 1 : 0

  listener_arn = aws_lb_listener.https[0].arn
  priority     = 100

  # The console stores this rule with both target_group_arn and forward; the API
  # stores only forward. Same routing either way: see the lifecycle below.
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn

    forward {
      target_group {
        arn = aws_lb_target_group.app.arn
      }

      stickiness {
        enabled  = false
        duration = 3600
      }
    }
  }

  condition {
    host_header {
      values = [local.api_domain_name]
    }
  }

  # Otherwise a Terraform-created rule shows target_group_arn as a change on
  # every plan. The forward block above is what actually routes traffic.
  lifecycle {
    ignore_changes = [action[0].target_group_arn]
  }
}
