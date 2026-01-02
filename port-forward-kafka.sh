#!/bin/bash

# Kafka Port Forwarding Script for Colima
# This script forwards Kafka broker ports to localhost

echo "🔌 Setting up Kafka Port Forwarding..."
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Kill any existing port-forward processes
echo "Cleaning up existing port forwards..."
pkill -f "kubectl port-forward.*kafka.*-n kafka-cluster" 2>/dev/null
sleep 2

# Check if pods are ready
if ! kubectl get pods -n kafka-cluster kafka-0 kafka-1 kafka-2 &>/dev/null; then
    echo "❌ Error: Kafka pods not found. Make sure the cluster is deployed."
    exit 1
fi

echo "Starting port forwarding for Kafka brokers..."
echo ""

# Forward kafka-0 (port 9092 → 30092)
kubectl port-forward -n kafka-cluster svc/kafka1 30092:9092 > /dev/null 2>&1 &
KAFKA1_PID=$!
echo "✓ kafka-0: localhost:30092 → kafka-0:9092 (PID: $KAFKA1_PID)"

# Forward kafka-1 (port 9093 → 30093)
kubectl port-forward -n kafka-cluster svc/kafka2 30093:9093 > /dev/null 2>&1 &
KAFKA2_PID=$!
echo "✓ kafka-1: localhost:30093 → kafka-1:9093 (PID: $KAFKA2_PID)"

# Forward kafka-2 (port 9094 → 30094)
kubectl port-forward -n kafka-cluster svc/kafka3 30094:9094 > /dev/null 2>&1 &
KAFKA3_PID=$!
echo "✓ kafka-2: localhost:30094 → kafka-2:9094 (PID: $KAFKA3_PID)"

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ Port forwarding active!"
echo ""
echo "Your Spring Boot app can now connect to:"
echo "  Bootstrap Servers: localhost:30092,localhost:30093,localhost:30094"
echo ""
echo "⚠️  Keep this terminal open! Closing it will stop port forwarding."
echo ""
echo "To stop port forwarding:"
echo "  Press Ctrl+C or run: pkill -f 'kubectl port-forward.*kafka'"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""

# Wait for port forwards to be ready
sleep 3

# Test connections
echo "Testing connections..."
for port in 30092 30093 30094; do
    if timeout 2 bash -c "echo > /dev/tcp/localhost/$port" 2>/dev/null; then
        echo "  ✓ localhost:$port is accessible"
    else
        echo "  ✗ localhost:$port failed (may need a moment to initialize)"
    fi
done

echo ""
echo "Port forwarding is running. Press Ctrl+C to stop."
echo ""

# Keep script running and handle Ctrl+C
trap "echo ''; echo 'Stopping port forwarding...'; kill $KAFKA1_PID $KAFKA2_PID $KAFKA3_PID 2>/dev/null; exit 0" INT TERM

# Wait indefinitely
wait

