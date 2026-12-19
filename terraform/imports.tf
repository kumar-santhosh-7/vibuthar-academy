# One-time imports of resources created in the AWS console of the vibuthar
# account (workspace "default"). Other workspaces skip them. Once
# `terraform apply` has run in "default" and they are in state, delete this file.

import {
  for_each = terraform.workspace == "default" ? toset(["0"]) : toset([])
  to       = aws_lb_listener.https[0]
  id       = "arn:aws:elasticloadbalancing:ap-south-1:649058762344:listener/app/ias-academy/2b124338326082f8/5196292d88f023f1"
}

import {
  for_each = terraform.workspace == "default" ? toset(["0"]) : toset([])
  to       = aws_lb_listener_rule.api[0]
  id       = "arn:aws:elasticloadbalancing:ap-south-1:649058762344:listener-rule/app/ias-academy/2b124338326082f8/5196292d88f023f1/9e02af089d8ff903"
}
