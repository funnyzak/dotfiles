# Description: ADB (Android Debug Bridge) related aliases for Android development and debugging. Use "adb-help" for more information.

# Helper functions
# ---------------

# Helper function to check if adb is installed
_adb_check_installed() {
  if ! command -v adb >/dev/null 2>&1; then
    echo >&2 "Error: adb is not installed. Please install Android SDK platform tools first."
    return 1
  fi
  return 0
}

# Helper function to display error message
_adb_error() {
  echo >&2 "Error: $1"
  return 1
}

# Check the selected device once; adb honors ANDROID_SERIAL itself.
_adb_require_device() {
  _adb_check_installed || return 1
  if ! adb get-state >/dev/null 2>&1; then
    _adb_error "No ready device selected. Connect/authorize a device; set ANDROID_SERIAL if multiple devices are connected."
    return 1
  fi
}

# Basic Device Commands
# -------------------

_adb_aliases_adb_devices() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "List all connected Android devices."
    echo "Usage: adb-devices"
    return 0
  fi

  # Check if adb is installed
  _adb_check_installed || return 1

  echo "Listing connected Android devices..."
  adb devices -l
}

alias adb-devices='_adb_aliases_adb_devices' # List all connected Android devices with details

_adb_aliases_adb_connect() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Connect to a device over TCP/IP."
    echo "Usage: adb-connect <ip_address[:port]>"
    echo "Example: adb-connect 192.168.1.100:5555"
    return 0
  fi

  # Check if adb is installed
  _adb_check_installed || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No IP address specified. Please provide an IP address."
    return 1
  fi

  echo "Connecting to device at $1..."
  adb connect "$1"
}

alias adb-connect='_adb_aliases_adb_connect' # Connect to a device over TCP/IP

_adb_aliases_adb_disconnect() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Disconnect from a device over TCP/IP."
    echo "Usage: adb-disconnect [ip_address[:port]]"
    echo "Example: adb-disconnect 192.168.1.100:5555"
    return 0
  fi

  # Check if adb is installed
  _adb_check_installed || return 1

  if [ $# -eq 0 ]; then
    echo "Disconnecting from all connected devices..."
    adb disconnect
  else
    echo "Disconnecting from device at $1..."
    adb disconnect "$1"
  fi
}

alias adb-disconnect='_adb_aliases_adb_disconnect' # Disconnect from a device over TCP/IP

_adb_aliases_adb_tcpip() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Restart adb in TCP/IP mode on the specified port."
    echo "Usage: adb-tcpip <port_number:5555>"
    return 0
  fi

  _adb_require_device || return 1

  # Use default port if not specified
  local port=${1:-5555}

  echo "Restarting adb in TCP/IP mode on port $port..."
  adb tcpip "$port"
}

alias adb-tcpip='_adb_aliases_adb_tcpip' # Restart adb in TCP/IP mode

_adb_aliases_adb_usb() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Restart adb in USB mode."
    echo "Usage: adb-usb"
    return 0
  fi

  _adb_require_device || return 1

  echo "Restarting adb in USB mode..."
  adb usb
}

alias adb-usb='_adb_aliases_adb_usb' # Restart adb in USB mode

_adb_aliases_adb_reboot() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Reboot the device."
    echo "Usage: adb-reboot [bootloader|recovery|sideload|sideload-auto-reboot]"
    return 0
  fi

  _adb_require_device || return 1

  if [ $# -eq 0 ]; then
    echo "Rebooting device..."
    adb reboot
  else
    echo "Rebooting device into $1 mode..."
    adb reboot "$1"
  fi
}

alias adb-reboot='_adb_aliases_adb_reboot' # Reboot the device

# Application Management Commands
# -----------------------------

_adb_aliases_adb_install() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Install an APK on the device."
    echo "Usage: adb-install [-r] [-g] [-t] <apk_path>"
    echo "Options:"
    echo "  -r: Replace existing application"
    echo "  -g: Grant all runtime permissions"
    echo "  -t: Allow test packages"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No APK file specified. Please provide an APK file path."
    return 1
  fi

  # Get the last argument as the APK path
  local apk_path="${@: -1}"

  # Check if the APK file exists
  if [ ! -f "$apk_path" ]; then
    _adb_error "APK file not found: $apk_path"
    return 1
  fi

  echo "Installing $apk_path..."
  adb install "$@"
}

alias adb-install='_adb_aliases_adb_install' # Install an APK on the device

_adb_aliases_adb_uninstall() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Uninstall an application from the device."
    echo "Usage: adb-uninstall [-k] <package_name>"
    echo "Options:"
    echo "  -k: Keep the data and cache directories"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No package name specified. Please provide a package name."
    return 1
  fi

  echo "Uninstalling package $@..."
  adb uninstall "$@"
}

alias adb-uninstall='_adb_aliases_adb_uninstall' # Uninstall an application from the device

_adb_aliases_adb_packages() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "List all installed packages on the device."
    echo "Usage: adb-packages [-s|-3|-f]"
    echo "Options:"
    echo "  -s: List system packages only"
    echo "  -3: List third-party packages only"
    echo "  -f: List package name and associated file"
    return 0
  fi

  _adb_require_device || return 1

  local option=""
  if [ $# -gt 0 ]; then
    option="$1"
  fi

  echo "Listing installed packages..."
  adb shell pm list packages "$option"
}

alias adb-packages='_adb_aliases_adb_packages' # List all installed packages on the device

_adb_aliases_adb_clear() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Clear app data for a specific package."
    echo "Usage: adb-clear <package_name>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No package name specified. Please provide a package name."
    return 1
  fi

  echo "Clearing data for package $1..."
  adb shell pm clear "$1"
}

alias adb-clear='_adb_aliases_adb_clear' # Clear app data for a specific package

_adb_aliases_adb_start() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Start an application on the device."
    echo "Usage: adb-start <package_name/activity_name>"
    echo "Example: adb-start com.android.settings/com.android.settings.Settings"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No package/activity specified. Please provide a package/activity name."
    return 1
  fi

  echo "Starting $1..."
  adb shell am start -n "$1"
}

alias adb-start='_adb_aliases_adb_start' # Start an application on the device

_adb_aliases_adb_stop() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Force stop an application on the device."
    echo "Usage: adb-stop <package_name>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No package name specified. Please provide a package name."
    return 1
  fi

  echo "Force stopping $1..."
  adb shell am force-stop "$1"
}

alias adb-stop='_adb_aliases_adb_stop' # Force stop an application on the device

# File Management Commands
# ----------------------

_adb_aliases_adb_push() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Push a file or directory to the device."
    echo "Usage: adb-push <local_path> <remote_path>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -lt 2 ]; then
    _adb_error "Insufficient parameters. Please provide both local and remote paths."
    return 1
  fi

  # Check if the local file exists
  if [ ! -e "$1" ]; then
    _adb_error "Local file or directory not found: $1"
    return 1
  fi

  echo "Pushing $1 to $2..."
  adb push "$1" "$2"
}

alias adb-push='_adb_aliases_adb_push' # Push a file or directory to the device

_adb_aliases_adb_pull() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Pull a file or directory from the device."
    echo "Usage: adb-pull <remote_path> [local_path]"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No remote path specified. Please provide a remote path."
    return 1
  fi

  if [ $# -eq 1 ]; then
    echo "Pulling $1 to current directory..."
    adb pull "$1" .
  else
    echo "Pulling $1 to $2..."
    adb pull "$1" "$2"
  fi
}

alias adb-pull='_adb_aliases_adb_pull' # Pull a file or directory from the device

_adb_aliases_adb_ls() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "List files on the device."
    echo "Usage: adb-ls [remote_path:/sdcard]"
    return 0
  fi

  _adb_require_device || return 1

  local remote_path=${1:-/sdcard}

  echo "Listing files in $remote_path..."
  adb shell ls -la "$remote_path"
}

alias adb-ls='_adb_aliases_adb_ls' # List files on the device

_adb_aliases_adb_rm() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Remove a file or directory from the device."
    echo "Usage: adb-rm <remote_path>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No remote path specified. Please provide a remote path."
    return 1
  fi

  echo "Removing $1 from device..."
  adb shell rm -rf "$1"
}

alias adb-rm='_adb_aliases_adb_rm' # Remove a file or directory from the device

# Logging and Debugging Commands
# ----------------------------

_adb_aliases_adb_logcat() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "View device log output."
    echo "Usage: adb-logcat [options] [filter_spec]"
    echo "Example: adb-logcat -v time ActivityManager:I *:E"
    return 0
  fi

  _adb_require_device || return 1

  echo "Starting logcat..."
  adb logcat "$@"
}

alias adb-logcat='_adb_aliases_adb_logcat' # View device log output

_adb_aliases_adb_logcat_clear() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Clear the logcat buffer."
    echo "Usage: adb-logcat-clear"
    return 0
  fi

  _adb_require_device || return 1

  echo "Clearing logcat buffer..."
  adb logcat -c
}

alias adb-logcat-clear='_adb_aliases_adb_logcat_clear' # Clear the logcat buffer

_adb_aliases_adb_bugreport() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Generate a bug report from the device."
    echo "Usage: adb-bugreport [output_path:./bugreport.zip]"
    return 0
  fi

  _adb_require_device || return 1

  local output_path=${1:-./bugreport.zip}

  echo "Generating bug report to $output_path..."
  adb bugreport "$output_path"
}

alias adb-bugreport='_adb_aliases_adb_bugreport' # Generate a bug report from the device

# Screen and Input Commands
# -----------------------

_adb_aliases_adb_screenshot() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Take a screenshot from the device."
    echo "Usage: adb-screenshot [output_path:./screenshot.png]"
    return 0
  fi

  _adb_require_device || return 1

  local output_path=${1:-./screenshot.png}
  local temp_path="/sdcard/screenshot.png"

  echo "Taking screenshot..."
  adb shell screencap -p "$temp_path"
  adb pull "$temp_path" "$output_path"
  adb shell rm "$temp_path"

  echo "Screenshot saved to $output_path"
}

alias adb-screenshot='_adb_aliases_adb_screenshot' # Take a screenshot from the device

_adb_aliases_adb_screenrecord() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Record the device screen."
    echo "Usage: adb-screenrecord [output_path:./screenrecord.mp4] [time_limit_seconds:180]"
    return 0
  fi

  _adb_require_device || return 1

  local output_path=${1:-./screenrecord.mp4}
  local time_limit=${2:-180}
  local temp_path="/sdcard/screenrecord.mp4"

  echo "Recording screen for $time_limit seconds..."
  echo "Press Ctrl+C to stop recording early."

  adb shell "screenrecord --time-limit $time_limit $temp_path"
  adb pull "$temp_path" "$output_path"
  adb shell rm "$temp_path"

  echo "Screen recording saved to $output_path"
}

alias adb-screenrecord='_adb_aliases_adb_screenrecord' # Record the device screen

_adb_aliases_adb_tap() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Simulate a tap on the screen."
    echo "Usage: adb-tap <x_coordinate> <y_coordinate>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -lt 2 ]; then
    _adb_error "Insufficient parameters. Please provide both x and y coordinates."
    return 1
  fi

  echo "Tapping at coordinates ($1, $2)..."
  adb shell input tap "$1" "$2"
}

alias adb-tap='_adb_aliases_adb_tap' # Simulate a tap on the screen

_adb_aliases_adb_swipe() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Simulate a swipe on the screen."
    echo "Usage: adb-swipe <x1> <y1> <x2> <y2> [duration_ms:300]"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -lt 4 ]; then
    _adb_error "Insufficient parameters. Please provide x1, y1, x2, and y2 coordinates."
    return 1
  fi

  local duration=${5:-300}

  echo "Swiping from ($1, $2) to ($3, $4) with duration $duration ms..."
  adb shell input swipe "$1" "$2" "$3" "$4" "$duration"
}

alias adb-swipe='_adb_aliases_adb_swipe' # Simulate a swipe on the screen

_adb_aliases_adb_text() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Input text on the device."
    echo "Usage: adb-text <text>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No text specified. Please provide text to input."
    return 1
  fi

  echo "Inputting text: $1"
  adb shell input text "$1"
}

alias adb-text='_adb_aliases_adb_text' # Input text on the device

_adb_aliases_adb_key() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Simulate a keyevent on the device."
    echo "Usage: adb-key <keycode>"
    echo "Common keycodes: KEYCODE_HOME (3), KEYCODE_BACK (4), KEYCODE_MENU (82)"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -eq 0 ]; then
    _adb_error "No keycode specified. Please provide a keycode."
    return 1
  fi

  echo "Sending keyevent: $1"
  adb shell input keyevent "$1"
}

alias adb-key='_adb_aliases_adb_key' # Simulate a keyevent on the device

# Network Commands
# --------------

_adb_aliases_adb_wifi() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Enable wireless debugging on device."
    echo "Usage: adb-wifi"
    return 0
  fi

  _adb_require_device || return 1

  local device_ip
  device_ip=$(adb shell ip route | awk "{print \$9}" | head -n 1)

  if [ -z "$device_ip" ]; then
    _adb_error "Could not determine device IP address. Make sure the device is connected to WiFi."
    return 1
  fi

  echo "Device IP: $device_ip"
  echo "Enabling TCP/IP mode..."
  adb tcpip 5555

  echo "Wait a moment for the device to switch to TCP/IP mode..."
  sleep 3

  echo "Connecting to $device_ip:5555..."
  adb connect "$device_ip:5555"

  echo "You can now disconnect the USB cable and continue using ADB wirelessly."
}

alias adb-wifi='_adb_aliases_adb_wifi' # Enable wireless debugging on device

_adb_aliases_adb_forward() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Forward local port to device port."
    echo "Usage: adb-forward <local_port> <remote_port>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -lt 2 ]; then
    _adb_error "Insufficient parameters. Please provide both local and remote ports."
    return 1
  fi

  echo "Forwarding local port $1 to device port $2..."
  adb forward tcp:"$1" tcp:"$2"
}

alias adb-forward='_adb_aliases_adb_forward' # Forward local port to device port

_adb_aliases_adb_reverse() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Reverse forward device port to local port."
    echo "Usage: adb-reverse <remote_port> <local_port>"
    return 0
  fi

  _adb_require_device || return 1

  # Verify parameters
  if [ $# -lt 2 ]; then
    _adb_error "Insufficient parameters. Please provide both remote and local ports."
    return 1
  fi

  echo "Reverse forwarding device port $1 to local port $2..."
  adb reverse tcp:"$1" tcp:"$2"
}

alias adb-reverse='_adb_aliases_adb_reverse' # Reverse forward device port to local port

# System Commands
# -------------

_adb_aliases_adb_shell() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Start a remote shell on the device."
    echo "Usage: adb-shell [command]"
    return 0
  fi

  _adb_require_device || return 1

  if [ $# -eq 0 ]; then
    echo "Starting interactive shell..."
    adb shell
  else
    echo "Running command: $@"
    adb shell "$@"
  fi
}

alias adb-shell='_adb_aliases_adb_shell' # Start a remote shell on the device

_adb_aliases_adb_prop() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Get or set a system property."
    echo "Usage: adb-prop [property_name] [property_value]"
    return 0
  fi

  _adb_require_device || return 1

  if [ $# -eq 0 ]; then
    echo "Listing all system properties..."
    adb shell getprop
  elif [ $# -eq 1 ]; then
    echo "Getting property: $1"
    adb shell getprop "$1"
  else
    echo "Setting property $1 to $2..."
    adb shell setprop "$1" "$2"
  fi
}

alias adb-prop='_adb_aliases_adb_prop' # Get or set a system property

_adb_aliases_adb_version() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Show ADB version."
    echo "Usage: adb-version"
    return 0
  fi

  # Check if adb is installed
  _adb_check_installed || return 1

  echo "ADB version:"
  adb version
}

alias adb-version='_adb_aliases_adb_version' # Show ADB version

_adb_aliases_adb_root() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Restart ADB with root permissions."
    echo "Usage: adb-root"
    return 0
  fi

  _adb_require_device || return 1

  echo "Restarting ADB with root permissions..."
  adb root
}

alias adb-root='_adb_aliases_adb_root' # Restart ADB with root permissions

_adb_aliases_adb_unroot() {
  if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    echo "Restart ADB without root permissions."
    echo "Usage: adb-unroot"
    return 0
  fi

  _adb_require_device || return 1

  echo "Restarting ADB without root permissions..."
  adb unroot
}

alias adb-unroot='_adb_aliases_adb_unroot' # Restart ADB without root permissions

# Help Command
# -----------

_adb_aliases_adb_help() {
  echo "ADB aliases help guide"
  echo "--------------------"
  echo ""
  echo "Device Commands:"
  echo "  adb-devices       - List all connected Android devices"
  echo "  adb-connect       - Connect to a device over TCP/IP"
  echo "  adb-disconnect    - Disconnect from a device over TCP/IP"
  echo "  adb-tcpip         - Restart adb in TCP/IP mode"
  echo "  adb-usb           - Restart adb in USB mode"
  echo "  adb-reboot        - Reboot the device"
  echo "  adb-wifi          - Enable wireless debugging on device"
  echo ""
  echo "Application Commands:"
  echo "  adb-install       - Install an APK on the device"
  echo "  adb-uninstall     - Uninstall an application from the device"
  echo "  adb-packages      - List all installed packages"
  echo "  adb-clear         - Clear app data for a specific package"
  echo "  adb-start         - Start an application on the device"
  echo "  adb-stop          - Force stop an application on the device"
  echo ""
  echo "File Management Commands:"
  echo "  adb-push          - Push a file or directory to the device"
  echo "  adb-pull          - Pull a file or directory from the device"
  echo "  adb-ls            - List files on the device"
  echo "  adb-rm            - Remove a file or directory from the device"
  echo ""
  echo "Logging and Debugging Commands:"
  echo "  adb-logcat        - View device log output"
  echo "  adb-logcat-clear  - Clear the logcat buffer"
  echo "  adb-bugreport     - Generate a bug report from the device"
  echo ""
  echo "Screen and Input Commands:"
  echo "  adb-screenshot    - Take a screenshot from the device"
  echo "  adb-screenrecord  - Record the device screen"
  echo "  adb-tap           - Simulate a tap on the screen"
  echo "  adb-swipe         - Simulate a swipe on the screen"
  echo "  adb-text          - Input text on the device"
  echo "  adb-key           - Simulate a keyevent on the device"
  echo ""
  echo "Network Commands:"
  echo "  adb-forward       - Forward local port to device port"
  echo "  adb-reverse       - Reverse forward device port to local port"
  echo ""
  echo "System Commands:"
  echo "  adb-shell         - Start a remote shell on the device"
  echo "  adb-prop          - Get or set a system property"
  echo "  adb-version       - Show ADB version"
  echo "  adb-root          - Restart ADB with root permissions"
  echo "  adb-unroot        - Restart ADB without root permissions"
}

alias adb-help='_adb_aliases_adb_help' # Show help information for ADB aliases
