curl https://developer.st.com/bundles/install/install.sh | bash -

echo "=== Settign  env var: CUBE_BUNDLE_REGISTRY=http://192.168.68.65:5031 ==="
export CUBE_BUNDLE_REGISTRY=http://192.168.68.65:5031

echo "=== Running: cube bundle install --project ==="
cube bundle install --project
