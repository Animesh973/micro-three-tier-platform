#!/usr/bin/env bash
set -euo pipefail

# Idempotently reconciles AWS VPC security group rules with Terraform state
# BEFORE `terraform plan`:
#   - Already in Terraform state -> skipped (Terraform plans no-op or in-place update).
#   - Exists in AWS outside state -> imported into state so Terraform skips if it
#     already matches or modifies it in-place if drifted (avoiding InvalidPermission.Duplicate).
#   - Does not exist in AWS -> skipped (Terraform creates it cleanly).

ENVIRONMENT="${1:?Usage: $0 <environment> <aws_region> <tfvars_file>}"
AWS_REGION="${2:?Usage: $0 <environment> <aws_region> <tfvars_file>}"
TFVARS_FILE="${3:?Usage: $0 <environment> <aws_region> <tfvars_file>}"

if ! command -v aws >/dev/null 2>&1; then
  echo "ERROR: aws CLI is required for reconciliation." >&2
  exit 1
fi
if ! command -v jq >/dev/null 2>&1; then
  echo "ERROR: jq is required for reconciliation." >&2
  exit 1
fi

read_tfvar() {
  local key="$1"
  local fallback="${2:-}"
  local val
  val="$(sed -nE "s/^[[:space:]]*${key}[[:space:]]*=[[:space:]]*\"([^\"]+)\".*/\1/p" "$TFVARS_FILE" | head -n 1 || true)"
  if [ -n "$val" ]; then
    printf '%s' "$val"
  else
    printf '%s' "$fallback"
  fi
}

PROJECT_NAME="$(read_tfvar "project_name" "veridox")"
VPC_CIDR="$(read_tfvar "vpc_cidr" "10.0.0.0/16")"
SSH_ALLOWED_CIDR="$(read_tfvar "ssh_allowed_cidr" "")"
PREFIX="${PROJECT_NAME}-${ENVIRONMENT}"

if [ -z "$SSH_ALLOWED_CIDR" ]; then
  echo "ERROR: Could not read ssh_allowed_cidr from ${TFVARS_FILE}." >&2
  exit 1
fi

echo "[reconcile] Environment=${ENVIRONMENT}, Region=${AWS_REGION}, Prefix=${PREFIX}"

# Cache Terraform state addresses once for fast lookup.
STATE_LIST="$(terraform state list 2>/dev/null || true)"

in_state() {
  local addr="$1"
  printf '%s\n' "$STATE_LIST" | grep -Fxq "$addr"
}

# Fetch security groups for this deployment once.
SG_JSON="$(aws ec2 describe-security-groups \
  --region "$AWS_REGION" \
  --filters "Name=group-name,Values=${PREFIX}-*" \
  --query 'SecurityGroups[].{GroupName:GroupName,GroupId:GroupId}' \
  --output json)"

get_sg_id() {
  local sg_name="$1"
  printf '%s' "$SG_JSON" | jq -r --arg n "$sg_name" '.[] | select(.GroupName == $n) | .GroupId' | head -n 1
}

reconcile_rule() {
  local state_addr="$1"
  local sg_name="$2"
  local is_egress="$3"     # true | false
  local proto="$4"         # tcp | -1
  local from_port="$5"     # e.g. 22, 80, -1
  local to_port="$6"       # e.g. 22, 80, -1
  local match_type="$7"    # cidr | ref_sg
  local match_value="$8"   # CIDR string or referenced SG name

  if in_state "$state_addr"; then
    echo "[skip] ${state_addr} (already in Terraform state)"
    return 0
  fi

  local sg_id
  sg_id="$(get_sg_id "$sg_name")"
  if [ -z "$sg_id" ]; then
    echo "[skip] ${state_addr} (security group ${sg_name} does not exist yet; Terraform will create it)"
    return 0
  fi

  local rules_json rule_id=""
  rules_json="$(aws ec2 describe-security-group-rules \
    --region "$AWS_REGION" \
    --filters "Name=group-id,Values=${sg_id}" \
    --output json)"

  if [ "$match_type" = "cidr" ]; then
    rule_id="$(printf '%s' "$rules_json" | jq -r \
      --argjson egress "$is_egress" \
      --arg proto "$proto" \
      --argjson from "$from_port" \
      --argjson to "$to_port" \
      --arg cidr "$match_value" \
      '.SecurityGroupRules[]
       | select(.IsEgress == $egress
                and .IpProtocol == $proto
                and (.FromPort // -1) == $from
                and (.ToPort // -1) == $to
                and (.CidrIpv4 // "") == $cidr)
       | .SecurityGroupRuleId' | head -n 1)"
  else
    local ref_sg_id
    ref_sg_id="$(get_sg_id "$match_value")"
    if [ -z "$ref_sg_id" ]; then
      echo "[skip] ${state_addr} (referenced SG ${match_value} does not exist yet)"
      return 0
    fi
    rule_id="$(printf '%s' "$rules_json" | jq -r \
      --argjson egress "$is_egress" \
      --arg proto "$proto" \
      --argjson from "$from_port" \
      --argjson to "$to_port" \
      --arg ref "$ref_sg_id" \
      '.SecurityGroupRules[]
       | select(.IsEgress == $egress
                and .IpProtocol == $proto
                and (.FromPort // -1) == $from
                and (.ToPort // -1) == $to
                and (.ReferencedGroupInfo.GroupId // "") == $ref)
       | .SecurityGroupRuleId' | head -n 1)"
  fi

  if [ -n "$rule_id" ]; then
    echo "[import] ${state_addr} <- ${rule_id} (exists in AWS; Terraform will skip if matching or update in-place if drifted)"
    terraform import -input=false -var-file="$TFVARS_FILE" "$state_addr" "$rule_id"
    STATE_LIST="${STATE_LIST}"$'\n'"${state_addr}"
  else
    echo "[create] ${state_addr} (not found in AWS; Terraform will create it)"
  fi
}

# Ingress rules (mirrors modules/security/main.tf)
# ALB rules (commented out — replaced by Nginx Load Balancer)
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.public_alb_http"           "${PREFIX}-public-alb-sg"   "false" "tcp" 80   80   "cidr"   "0.0.0.0/0"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.internal_alb_backend"      "${PREFIX}-internal-alb-sg" "false" "tcp" 8081 8081 "ref_sg" "${PREFIX}-frontend-ec2-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.internal_alb_from_bastion" "${PREFIX}-internal-alb-sg" "false" "tcp" 8081 8081 "ref_sg" "${PREFIX}-bastion-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.frontend_from_public_alb"  "${PREFIX}-frontend-ec2-sg" "false" "tcp" 80   80   "ref_sg" "${PREFIX}-public-alb-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.backend_from_internal_alb" "${PREFIX}-backend-ec2-sg"  "false" "tcp" 8081 8081 "ref_sg" "${PREFIX}-internal-alb-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.nginx_lb_http"                  "${PREFIX}-nginx-lb-sg"     "false" "tcp" 80   80   "cidr"   "0.0.0.0/0"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.nginx_lb_backend_from_frontend" "${PREFIX}-nginx-lb-sg"     "false" "tcp" 8081 8081 "ref_sg" "${PREFIX}-frontend-ec2-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.nginx_lb_backend_from_bastion"  "${PREFIX}-nginx-lb-sg"     "false" "tcp" 8081 8081 "ref_sg" "${PREFIX}-bastion-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.nginx_lb_ssh_from_bastion"      "${PREFIX}-nginx-lb-sg"     "false" "tcp" 22   22   "ref_sg" "${PREFIX}-bastion-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.frontend_from_nginx_lb"         "${PREFIX}-frontend-ec2-sg" "false" "tcp" 80   80   "ref_sg" "${PREFIX}-nginx-lb-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.backend_from_nginx_lb"          "${PREFIX}-backend-ec2-sg"  "false" "tcp" 8081 8081 "ref_sg" "${PREFIX}-nginx-lb-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.ssm_from_nginx_lb"              "${PREFIX}-ssm-endpoint-sg" "false" "tcp" 443  443  "ref_sg" "${PREFIX}-nginx-lb-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.efs_from_backend"          "${PREFIX}-efs-sg"          "false" "tcp" 2049 2049 "ref_sg" "${PREFIX}-backend-ec2-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.ssm_from_frontend"         "${PREFIX}-ssm-endpoint-sg" "false" "tcp" 443  443  "ref_sg" "${PREFIX}-frontend-ec2-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.ssm_from_backend"          "${PREFIX}-ssm-endpoint-sg" "false" "tcp" 443  443  "ref_sg" "${PREFIX}-backend-ec2-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.bastion_ssh"               "${PREFIX}-bastion-sg"      "false" "tcp" 22   22   "cidr"   "${SSH_ALLOWED_CIDR}"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.frontend_ssh_from_bastion" "${PREFIX}-frontend-ec2-sg" "false" "tcp" 22   22   "ref_sg" "${PREFIX}-bastion-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.backend_ssh_from_bastion"  "${PREFIX}-backend-ec2-sg"  "false" "tcp" 22   22   "ref_sg" "${PREFIX}-bastion-sg"
# Prometheus rules (commented out — replaced by direct CloudWatch APIs)
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.frontend_node_exporter"    "${PREFIX}-frontend-ec2-sg" "false" "tcp" 9100 9100 "ref_sg" "${PREFIX}-monitoring-ec2-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.backend_node_exporter"     "${PREFIX}-backend-ec2-sg"  "false" "tcp" 9100 9100 "ref_sg" "${PREFIX}-monitoring-ec2-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.backend_prometheus_metrics" "${PREFIX}-backend-ec2-sg" "false" "tcp" 8081 8081 "ref_sg" "${PREFIX}-monitoring-ec2-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.prometheus_from_grafana"   "${PREFIX}-monitoring-ec2-sg" "false" "tcp" 9090 9090 "ref_sg" "${PREFIX}-grafana-ec2-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.prometheus_from_bastion"   "${PREFIX}-monitoring-ec2-sg" "false" "tcp" 9090 9090 "ref_sg" "${PREFIX}-bastion-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.grafana_from_bastion"      "${PREFIX}-grafana-ec2-sg"  "false" "tcp" 3000 3000 "ref_sg" "${PREFIX}-bastion-sg"
# reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.ssm_from_monitoring"       "${PREFIX}-ssm-endpoint-sg" "false" "tcp" 443  443  "ref_sg" "${PREFIX}-monitoring-ec2-sg"
reconcile_rule "module.security.aws_vpc_security_group_ingress_rule.ssm_from_grafana"          "${PREFIX}-ssm-endpoint-sg" "false" "tcp" 443  443  "ref_sg" "${PREFIX}-grafana-ec2-sg"

# Egress rules (mirrors modules/security/main.tf)
# ALB egress rules (commented out — replaced by Nginx Load Balancer)
# reconcile_rule "module.security.aws_vpc_security_group_egress_rule.public_alb_outbound"        "${PREFIX}-public-alb-sg"   "true"  "-1"  -1   -1   "cidr"   "0.0.0.0/0"
# reconcile_rule "module.security.aws_vpc_security_group_egress_rule.internal_alb_outbound"      "${PREFIX}-internal-alb-sg" "true"  "-1"  -1   -1   "cidr"   "0.0.0.0/0"
reconcile_rule "module.security.aws_vpc_security_group_egress_rule.nginx_lb_outbound"          "${PREFIX}-nginx-lb-sg"     "true"  "-1"  -1   -1   "cidr"   "0.0.0.0/0"
reconcile_rule "module.security.aws_vpc_security_group_egress_rule.frontend_outbound"          "${PREFIX}-frontend-ec2-sg" "true"  "-1"  -1   -1   "cidr"   "0.0.0.0/0"
reconcile_rule "module.security.aws_vpc_security_group_egress_rule.backend_outbound"           "${PREFIX}-backend-ec2-sg"  "true"  "-1"  -1   -1   "cidr"   "0.0.0.0/0"
reconcile_rule "module.security.aws_vpc_security_group_egress_rule.efs_outbound"               "${PREFIX}-efs-sg"          "true"  "-1"  -1   -1   "cidr"   "${VPC_CIDR}"
reconcile_rule "module.security.aws_vpc_security_group_egress_rule.ssm_outbound"               "${PREFIX}-ssm-endpoint-sg" "true"  "-1"  -1   -1   "cidr"   "${VPC_CIDR}"
reconcile_rule "module.security.aws_vpc_security_group_egress_rule.bastion_outbound"           "${PREFIX}-bastion-sg"      "true"  "-1"  -1   -1   "cidr"   "0.0.0.0/0"
# reconcile_rule "module.security.aws_vpc_security_group_egress_rule.monitoring_outbound"        "${PREFIX}-monitoring-ec2-sg" "true" "-1" -1   -1   "cidr"   "0.0.0.0/0"
reconcile_rule "module.security.aws_vpc_security_group_egress_rule.grafana_outbound"           "${PREFIX}-grafana-ec2-sg"  "true"  "-1"  -1   -1   "cidr"   "0.0.0.0/0"

echo "[reconcile] Completed successfully."
