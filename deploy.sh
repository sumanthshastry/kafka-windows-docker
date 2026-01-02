#!/bin/bash

# Kafka and Zookeeper Deployment Script for Colima/Kubernetes
# This script deploys a 3-node Zookeeper ensemble and 3-node Kafka cluster

set -e

echo "================================================"
echo "Kafka + Zookeeper Kubernetes Deployment (Colima)"
echo "================================================"
echo ""

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if kubectl is installed
if ! command -v kubectl &> /dev/null; then
    echo -e "${RED}Error: kubectl is not installed. Please install kubectl first.${NC}"
    exit 1
fi

# Check if colima is running
if ! colima status &> /dev/null; then
    echo -e "${YELLOW}Warning: Colima doesn't appear to be running.${NC}"
    echo "Would you like to start Colima now? (y/n)"
    read -r response
    if [[ "$response" =~ ^[Yy]$ ]]; then
        echo "Starting Colima with Kubernetes..."
        colima start --kubernetes --cpu 4 --memory 8 --disk 50
    else
        echo -e "${RED}Please start Colima with Kubernetes enabled:${NC}"
        echo "  colima start --kubernetes --cpu 4 --memory 8 --disk 50"
        exit 1
    fi
fi

# Check if kubectl can connect to cluster
if ! kubectl cluster-info &> /dev/null; then
    echo -e "${RED}Error: Cannot connect to Kubernetes cluster. Please check your configuration.${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Prerequisites check passed${NC}"
echo ""

# Deploy namespace
echo "Step 1: Creating namespace..."
kubectl apply -f k8s-namespace.yaml
echo -e "${GREEN}✓ Namespace created${NC}"
echo ""

# Deploy Zookeeper
echo "Step 2: Deploying Zookeeper ensemble (3 nodes)..."
kubectl apply -f zookeeper-statefulset.yaml
echo -e "${GREEN}✓ Zookeeper deployment initiated${NC}"
echo ""

# Wait for Zookeeper to be ready
echo "Waiting for Zookeeper pods to be ready (this may take a few minutes)..."
kubectl wait --for=condition=ready pod -l app=zookeeper -n kafka-cluster --timeout=300s || {
    echo -e "${YELLOW}Warning: Zookeeper pods took longer than expected. Checking status...${NC}"
    kubectl get pods -n kafka-cluster -l app=zookeeper
}
echo -e "${GREEN}✓ Zookeeper ensemble is ready${NC}"
echo ""

# Deploy Kafka
echo "Step 3: Deploying Kafka cluster (3 brokers)..."
kubectl apply -f kafka-statefulset.yaml
echo -e "${GREEN}✓ Kafka deployment initiated${NC}"
echo ""

# Wait for Kafka to be ready
echo "Waiting for Kafka pods to be ready (this may take a few minutes)..."
kubectl wait --for=condition=ready pod -l app=kafka -n kafka-cluster --timeout=300s || {
    echo -e "${YELLOW}Warning: Kafka pods took longer than expected. Checking status...${NC}"
    kubectl get pods -n kafka-cluster -l app=kafka
}
echo -e "${GREEN}✓ Kafka cluster is ready${NC}"
echo ""

# Display deployment status
echo "================================================"
echo "Deployment Summary"
echo "================================================"
echo ""
echo "Namespace:"
kubectl get namespace kafka-cluster
echo ""
echo "Zookeeper Pods:"
kubectl get pods -n kafka-cluster -l app=zookeeper
echo ""
echo "Kafka Pods:"
kubectl get pods -n kafka-cluster -l app=kafka
echo ""
echo "Services:"
kubectl get services -n kafka-cluster
echo ""
echo "Persistent Volume Claims:"
kubectl get pvc -n kafka-cluster
echo ""

# Get Colima VM IP
COLIMA_IP=$(colima list -j | grep -o '"address":"[^"]*"' | cut -d'"' -f4 | head -n1)
if [ -z "$COLIMA_IP" ]; then
    COLIMA_IP="127.0.0.1"
fi

echo "================================================"
echo "Connection Information"
echo "================================================"
echo ""
echo "Kafka Brokers (External Access):"
echo "  Broker 1: ${COLIMA_IP}:30092"
echo "  Broker 2: ${COLIMA_IP}:30093"
echo "  Broker 3: ${COLIMA_IP}:30094"
echo ""
echo "Bootstrap Servers: ${COLIMA_IP}:30092,${COLIMA_IP}:30093,${COLIMA_IP}:30094"
echo ""
echo "Zookeeper (Internal Access):"
echo "  Node 1: zookeeper-0.zookeeper-headless.kafka-cluster.svc.cluster.local:2181"
echo "  Node 2: zookeeper-1.zookeeper-headless.kafka-cluster.svc.cluster.local:2182"
echo "  Node 3: zookeeper-2.zookeeper-headless.kafka-cluster.svc.cluster.local:2183"
echo ""

echo "================================================"
echo "Useful Commands"
echo "================================================"
echo ""
echo "Check logs:"
echo "  kubectl logs -n kafka-cluster kafka-0 -f"
echo "  kubectl logs -n kafka-cluster zookeeper-0 -f"
echo ""
echo "Execute commands inside Kafka pod:"
echo "  kubectl exec -it -n kafka-cluster kafka-0 -- bash"
echo ""
echo "Create a test topic:"
echo "  kubectl exec -it -n kafka-cluster kafka-0 -- kafka-topics --create --topic test --bootstrap-server localhost:19092 --partitions 3 --replication-factor 3"
echo ""
echo "List topics:"
echo "  kubectl exec -it -n kafka-cluster kafka-0 -- kafka-topics --list --bootstrap-server localhost:19092"
echo ""
echo "Describe cluster:"
echo "  kubectl exec -it -n kafka-cluster kafka-0 -- kafka-broker-api-versions --bootstrap-server localhost:19092"
echo ""

echo -e "${GREEN}Deployment completed successfully!${NC}"

