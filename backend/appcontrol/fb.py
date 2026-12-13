"""Record a local danger alert instead of sending an FCM message."""
from .models import AlertHistory
from .utils import get_system_by_code


def send_danger_notification(system_code):
    system = get_system_by_code(system_code)
    if system is None:
        raise ValueError("System not found")
    return AlertHistory.objects.create(system=system, message="DANGER DETECTED! Check your app now!", is_danger=True)
