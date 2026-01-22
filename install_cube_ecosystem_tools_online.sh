#!/bin/bash

set -eu

VERSION=0.8.3
PLATFORM=x86_64

unameArchOut="$(uname -m)"
case "${unameArchOut}" in
    arm64*)     PLATFORM=aarch64;;
    *)          PLATFORM=x86_64;;
esac

unameOut="$(uname -s)"
case "${unameOut}" in
    Linux*)     DETECTED_OS=linux;;
    Darwin*)    DETECTED_OS=darwin;;
    CYGWIN*)    DETECTED_OS=windows;;
    MINGW*)     DETECTED_OS=windows;;
    *)          echo "Failed to install the cube-wrapper, platform $unameOut is unsupported." && exit 1
esac

export CUBE_BUNDLE_REGISTRY="${CUBE_BUNDLE_REGISTRY:-https://developer.st.com/bundles}"
URL="${CUBE_BUNDLE_REGISTRY}/c/cube-wrapper-${VERSION}-${PLATFORM}-${DETECTED_OS}.bundle"
INSTALL_PATH="${HOME}/.local/stm32cube"
INSTALL_BIN_PATH="${INSTALL_PATH}/bin"

function unpackCubeWrapperBundle() {
    rm -rf bin
    unzip cube-wrapper-*.bundle 'bin/*'
}


echo "This will install cube-wrapper for ${PLATFORM}-${DETECTED_OS} on your system (${INSTALL_PATH})."

mkdir -p $INSTALL_PATH
cd $INSTALL_PATH

# Clean up old temporary files
rm -f cube-wrapper-*.bundle

# Download a known version of cube-wrapper
echo "Downloading $URL ..."
curl -O $URL

# Unpack the bootstrap bundle
unpackCubeWrapperBundle
rm cube-wrapper-*.bundle

# Use the bootstraped version of cube-wrapper to download the latest bundle
bin/cube bundle --yes download cube-wrapper

# Unpack the newly downloaded bundle
unpackCubeWrapperBundle

PATH_LINE="export PATH=\"${INSTALL_BIN_PATH}:\$PATH\""

if [[ "$DETECTED_OS" == "windows" ]]; then
    pushd /tmp >/dev/null
    tmp_ps1=$(mktemp add-cube-to-path-XXXXX.ps1)
    cat >$tmp_ps1 <<EOF
\$cube_path = "\$HOME\\.local\\stm32cube\\bin"
\$path = [System.Environment]::GetEnvironmentVariable("Path", "User") -split ';'
if ( \$path -notcontains "\$cube_path" ) {
    echo "Adding \$cube_path to PATH"
    \$path = (,"\$cube_path" + \$path) -join ';'
    [System.Environment]::SetEnvironmentVariable("Path", "\$path", "User")
}
EOF
    powershell -noprofile -executionpolicy bypass -file $tmp_ps1
    rm -f $tmp_ps1
    popd >/dev/null
fi

ADDED_TO_PATH="0"
for f in ~/.bashrc ~/.zprofile; do
    ADD_TO_PATH="1"
    if [[ -f "$f" ]]; then
        # Make sure we only add the PATH if it is not already added
        if grep -q "$PATH_LINE" "$f"; then
            echo "Not adding to $f since it is already added"
            ADD_TO_PATH="0"
        fi
    fi

    if [[ "$ADD_TO_PATH" == "1" ]]; then
        echo "Adding ${INSTALL_BIN_PATH} to PATH in $f"
        echo "$PATH_LINE" >> "$f"
        ADDED_TO_PATH="1"
    fi
done

# Installing the cube-wrapper in the registry
if ! $INSTALL_BIN_PATH/cube bundle --yes install cube-wrapper*.bundle; then
    echo "Warning, failed to install the 'cube-wrapper' bundle. Please do this manually: 'cube bundle install cube-wrapper' to receive updates."
fi
rm cube-wrapper-*.bundle

if [[ "$DETECTED_OS" != "windows" ]]; then
  echo "If you use a different shell than \"bash\" or \"zsh\" you might need to add it to your system."
fi
if [[ "$ADDED_TO_PATH" == "1" ]]; then
    if [[ "$DETECTED_OS" == "windows" ]]; then
        echo "Please log out from Windows and then back in again to refresh your environment."
    else
        echo "To update the current running environment, please source your environment again:"
        echo "    For bash users: source ~/.bashrc"
        echo "    For zsh users: source ~/.zprofile"
    fi
fi

# Install the bundles required to run your own local bundle server...
cube bundle install node-22.19.0+st.2-x86_64-windows.bundle --yes
cube bundle install local-bundle-server-0.0.8-all.bundle --yes

# Need to set the Cube bundle registry to point to my own cloud with prepared bundles...
export CUBE_BUNDLE_REGISTRY=http://localhost:5031
cube bundle install --project --yes