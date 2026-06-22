# vault-setup.sh
#
# Demonstrates Vault securing a secret (the telemetry DB password)
# instead of hardcoding it in the app or in Kubernetes YAML.
#
# Run AFTER install-monitoring-stack.sh (vault is deployed in dev mode).
# Dev mode auto-unseals and gives you a root token — fine for a class
# demo, NEVER for real production use.

set -e

echo ">>> Exec into vault pod to enable KV secrets engine..."
kubectl exec -n monitoring -it vault-0 -- vault secrets enable -path=aquasphere kv-v2

echo ">>> Writing a sample secret (simulated DB password)..."
kubectl exec -n monitoring -it vault-0 -- vault kv put aquasphere/db-credentials \
  username="aquasphere_admin" \
  password="S3cur3W4terDB!2026"

echo ">>> Reading it back to prove it's stored & retrievable..."
kubectl exec -n monitoring -it vault-0 -- vault kv get aquasphere/db-credentials

echo ""
echo "DEMO TALKING POINT:"
echo "Instead of the app reading a password from an environment variable"
echo "or config file, in a full production setup it would call the Vault"
echo "API at runtime to fetch this secret, and Vault would issue short-"
echo "lived, auditable, revocable credentials -- this is the security"
echo "control satisfying the 'cyberattack resilience' requirement."
