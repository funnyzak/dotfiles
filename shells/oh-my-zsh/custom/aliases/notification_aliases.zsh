# Description: Notification related aliases for sending push notifications using Apprise.

# Apprise Push Notifications (requires Apprise and apprise command-line tool)
_notification_aliases_notif() {
  if [ $# -eq 0 ] || [ "$1" = "--help" ] || [ "$1" = "-h" ]; then
    echo 'Usage: notif <message> [tag:me]'
    return 0
  fi
  local message="$1" tag="${2:-me}"
  apprise -vv --tag="$tag" --body="$message" --title="Notification "
}

alias notif='_notification_aliases_notif' # Send push notification using Apprise

# Help function for notification aliases
alias notification-help='() {
  echo "Notification Aliases Help"
  echo "======================="
  echo "Available commands:"
  echo "  notif             - Send push notifications using Apprise"
  echo "  notification-help - Display this help message"
}' # Display help for notification aliases
