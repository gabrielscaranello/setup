#!/bin/bash

set -euo pipefail

# Follow project conventions: source utility helpers and use private functions
# NOTE: Hardware Testing Status — This script has been verified via automated unit and
# container integration tests. Bare-metal validation on physical NVIDIA/hybrid hardware
# is pending and will be performed to verify real-world edge cases.
source "scripts/_utils.sh" 2> /dev/null || true
source "scripts/system/_gpu_utils.sh" 2> /dev/null || true

_install_debian_driver() {
  local codename
  codename="$(get_debian_codename)"

  if is_debian_testing "$codename"; then
    echo "Installing kernel headers, firmware, and NVIDIA driver on Debian testing ($codename)..."
    install_packages linux-headers-amd64 firmware-misc-nonfree nvidia-driver nvidia-smi nvidia-settings
    return 0
  fi

  echo "Installing kernel headers, firmware, and NVIDIA driver on Debian from backports (${codename}-backports)..."
  install_packages_from_repo "${codename}-backports" nvidia-driver firmware-misc-nonfree linux-headers-amd64 nvidia-smi nvidia-settings 2> /dev/null \
    || install_packages_from_repo "${codename}-backports" nvidia-driver firmware-misc-nonfree linux-headers-amd64 2> /dev/null \
    || install_packages linux-headers-amd64 firmware-misc-nonfree nvidia-driver nvidia-smi nvidia-settings
}

_install_linuxmint_driver() {
  echo "Installing NVIDIA driver and utilities on Linux Mint..."
  install_packages ubuntu-drivers-common
  if command -v ubuntu-drivers > /dev/null 2>&1; then
    sudo ubuntu-drivers install 2> /dev/null || sudo ubuntu-drivers autoinstall
  fi
  install_packages nvidia-settings || true
}

_install_fedora_driver() {
  echo "Installing NVIDIA driver via RPM Fusion on Fedora..."
  install_packages akmod-nvidia xorg-x11-drv-nvidia-cuda xorg-x11-drv-nvidia-power
  echo "Triggering Akmods kernel module build..."
  sudo akmods --force 2> /dev/null || true
}

# Prints the kernel headers packages matching the Arch kernels installed (defaults to linux-headers)
_get_arch_kernel_headers() {
  local kernel found=0
  for kernel in linux linux-lts linux-zen linux-hardened; do
    if is_package_installed "$kernel"; then
      echo "${kernel}-headers"
      found=1
    fi
  done
  [ "$found" -eq 1 ] || echo "linux-headers"
}

_install_arch_driver() {
  echo "Installing kernel headers, NVIDIA driver and utilities on Arch Linux..."
  local headers=()
  local header
  while IFS= read -r header; do
    headers+=("$header")
  done < <(_get_arch_kernel_headers)
  install_packages "${headers[@]}" nvidia-open-dkms nvidia-utils nvidia-settings lib32-nvidia-utils
}

_install_opensuse_driver() {
  local version
  version="$(get_opensuse_version 2> /dev/null || echo "leap")"

  if [ "$version" = "tumbleweed" ]; then
    echo "openSUSE Tumbleweed utilizes native upstream kernel graphics drivers. Ensuring utilities..."
    install_packages nvidia-settings suse-prime
    return 0
  fi

  echo "Installing NVIDIA driver on openSUSE Leap (${version})..."
  install_packages x11-video-nvidiaG06 nvidia-settings suse-prime 2> /dev/null \
    || install_packages x11-video-nvidiaG06
}

_install_driver_packages() {
  local distro="$1"

  if [ "${NVIDIA_SKIP_KERNEL_BUILD:-0}" = "1" ]; then
    echo "NVIDIA_SKIP_KERNEL_BUILD is active. Skipping kernel module compilation step."
    return 0
  fi

  case "$distro" in
    debian | lmde) _install_debian_driver ;;
    linuxmint) _install_linuxmint_driver ;;
    fedora) _install_fedora_driver ;;
    arch) _install_arch_driver ;;
    opensuse*) _install_opensuse_driver ;;
  esac
}

_configure_drm_modeset() {
  local modprobe_dir="${MODPROBE_D_DIR:-/etc/modprobe.d}"
  sudo mkdir -p "$modprobe_dir"
  echo "Configuring Wayland DRM modesetting..."
  echo "options nvidia-drm modeset=1" | sudo tee "$modprobe_dir/nvidia-modeset.conf" > /dev/null
}

_configure_power_management_modprobe() {
  local modprobe_dir="${MODPROBE_D_DIR:-/etc/modprobe.d}"
  sudo mkdir -p "$modprobe_dir"

  echo "Configuring NVIDIA power management modprobe options..."
  echo "options nvidia NVreg_PreserveVideoMemoryAllocations=1" | sudo tee "$modprobe_dir/nvidia-power-management.conf" > /dev/null

  # Runtime D3 power management targets laptops (hybrid graphics); it is harmful on desktop GPUs
  if has_hybrid_gpu; then
    echo 'options nvidia "NVreg_DynamicPowerManagement=0x02"' | sudo tee "$modprobe_dir/nvidia-pm.conf" > /dev/null
  else
    sudo rm -f "$modprobe_dir/nvidia-pm.conf"
  fi
}

_configure_power_management_udev() {
  local udev_dir="${UDEV_RULES_DIR:-/etc/udev/rules.d}"
  sudo mkdir -p "$udev_dir"

  if ! has_hybrid_gpu; then
    sudo rm -f "$udev_dir/80-nvidia-pm.rules"
    return 0
  fi

  echo "Configuring NVIDIA PCIe RTD3 dynamic power management udev rules..."
  cat << 'EOF' | sudo tee "$udev_dir/80-nvidia-pm.rules" > /dev/null
# Enable runtime PM for NVIDIA VGA/3D controller devices on Driver binds
ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x03[0-9]*", ATTR{power/control}="auto", ATTR{remove}="0"
# Enable runtime PM for NVIDIA Audio devices on Driver binds
ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x040300", ATTR{power/control}="auto", ATTR{remove}="0"
# Enable runtime PM for NVIDIA USB xHCI Host Controller devices on Driver binds
ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c0330", ATTR{power/control}="auto", ATTR{remove}="0"
# Enable runtime PM for NVIDIA USB Type-C UCSI devices on Driver binds
ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10de", ATTR{class}=="0x0c8000", ATTR{power/control}="auto", ATTR{remove}="0"
EOF
}

_enable_nvidia_systemd_services() {
  if command -v systemctl > /dev/null 2>&1; then
    echo "Enabling NVIDIA power management and persistence services..."
    sudo systemctl enable nvidia-suspend.service nvidia-hibernate.service nvidia-resume.service 2> /dev/null || true
    sudo systemctl enable nvidia-persistenced.service 2> /dev/null || true
  fi
}

_configure_power_management() {
  _configure_power_management_modprobe
  _configure_power_management_udev
  _enable_nvidia_systemd_services
}

_configure_early_kms() {
  local mkinitcpio_file="${MKINITCPIO_CONF:-/etc/mkinitcpio.conf}"

  if [ -f "$mkinitcpio_file" ]; then
    echo "Configuring early KMS in mkinitcpio..."
    if ! grep -Eq "^MODULES=\(.*nvidia.*" "$mkinitcpio_file" 2> /dev/null; then
      # Append the modules and normalize spacing only inside the MODULES=(...) line
      sudo sed -i -E '/^MODULES=\(/ { s/\)/ nvidia nvidia_modeset nvidia_uvm nvidia_drm)/; s/\([[:space:]]+/(/; s/[[:space:]]+/ /g }' "$mkinitcpio_file" 2> /dev/null || true
      if command -v mkinitcpio > /dev/null 2>&1; then
        echo "Regenerating initramfs..."
        sudo mkinitcpio -P 2> /dev/null || true
      fi
    fi
  elif [ "${MODPROBE_D_DIR:-/etc/modprobe.d}" = "/etc/modprobe.d" ] && command -v update-initramfs > /dev/null 2>&1; then
    echo "Regenerating initramfs via update-initramfs..."
    sudo update-initramfs -u 2> /dev/null || true
  fi
}

_configure_power_and_modeset() {
  _configure_drm_modeset
  _configure_power_management
  _configure_early_kms
}

_setup_prime_run() {
  local prime_bin="${PRIME_RUN_PATH:-/usr/local/bin/prime-run}"

  if command -v prime-run > /dev/null 2>&1 || [ -f "$prime_bin" ]; then
    return 0
  fi

  echo "Setting up prime-run utility..."
  install_packages nvidia-prime 2> /dev/null || true

  if ! command -v prime-run > /dev/null 2>&1 && [ ! -f "$prime_bin" ]; then
    echo "Creating $prime_bin wrapper for PRIME render offload..."
    cat << 'EOF' | sudo tee "$prime_bin" > /dev/null
#!/bin/sh
__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia __VK_LAYER_NV_optimus=NVIDIA_only exec "$@"
EOF
    sudo chmod +x "$prime_bin"
  fi
}

_enable_switcheroo_control() {
  echo "Installing and enabling switcheroo-control service..."
  install_packages switcheroo-control 2> /dev/null || true

  if command -v systemctl > /dev/null 2>&1; then
    sudo systemctl enable --now switcheroo-control 2> /dev/null || sudo systemctl enable switcheroo-control 2> /dev/null || true
  fi
}

_setup_hybrid_tools() {
  echo "Setting up hybrid GPU management tools (switcheroo-control & prime-run)..."
  _setup_prime_run
  _enable_switcheroo_control
}

_setup_nvidia() {
  local distro
  distro="$(require_supported_distro)" || return 1

  if ! has_nvidia_gpu; then
    echo "No NVIDIA GPU detected. Skipping NVIDIA driver setup."
    return 0
  fi

  echo "NVIDIA GPU detected. Configuring drivers for '$distro'..."
  configure_gpu_repositories "$distro"
  _install_driver_packages "$distro"
  _configure_power_and_modeset

  if has_hybrid_gpu; then
    echo "Hybrid graphics detected (laptop configuration)."
    _setup_hybrid_tools
  else
    echo "Dedicated single-GPU configuration detected."
  fi
}

main() {
  echo "Setting up NVIDIA graphics drivers..."
  _setup_nvidia
  echo "setup-nvidia complete"
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
  main "$@"
fi
