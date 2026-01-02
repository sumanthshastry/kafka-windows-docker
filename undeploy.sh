#!/bin/bash

# Kafka and Zookeeper Undeployment Script for Kubernetes
# This script removes the Kafka and Zookeeper deployment from Kubernetes

set -e

echo "================================================"
echo "Kafka + Zookeeper Kubernetes Cleanup"
echo "================================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}Error: kubectl is not installed.${NC}"
    exit 1
fi

# Check if namespace exists
if ! kubectl get namespace kafka-cluster &> /dev/null; then
    echo -e "${YELLOW}Warning: kafka-cluster namespace does not exist. Nothing to clean up.${NC}"
    exit 0
fi

echo -e "${YELLOW}This will delete the entire Kafka and Zookeeper cluster along with all data.${NC}"
echo "Are you sure you want to proceed? (yes/no)"
read -r response

if [[ ! "$response" =~ ^[Yy][Ee][Ss]$ ]]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""
echo "Step 1: Deleting Kafka cluster..."
kubectl delete -f kafka-statefulset.yaml --ignore-not-found=true
echo -e "${GREEN}✓ Kafka cluster deleted${NC}"
echo ""

echo "Step 2: Deleting Zookeeper ensemble..."
kubectl delete -f zookeeper-statefulset.yaml --ignore-not-found=true
echo -e "${GREEN}✓ Zookeeper ensemble deleted${NC}"
echo ""

echo "Step 3: Deleting persistent volume claims..."
kubectl delete pvc -n kafka-cluster --all
echo -e "${GREEN}✓ Persistent volume claims deleted${NC}"
echo ""

echo "Step 4: Deleting namespace..."
kubectl delete -f k8s-namespace.yaml --ignore-not-found=true
echo -e "${GREEN}✓ Namespace deleted${NC}"
echo ""

echo -e "${GREEN}Cleanup completed successfully!${NC}"

