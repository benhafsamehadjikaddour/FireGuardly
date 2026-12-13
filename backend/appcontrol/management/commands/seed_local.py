from django.core.management.base import BaseCommand
from appcontrol.models import System, SensorData, DeviceStatus
from appcontrol.utils import get_system_by_code

class Command(BaseCommand):
    help = "Create a local test system and initial state without resetting existing data."
    def add_arguments(self, parser):
        parser.add_argument("--code", default="abc123")
    def handle(self, *args, **options):
        code = options["code"].strip()
        system = get_system_by_code(code) or System.objects.create(system_code=code)
        DeviceStatus.objects.get_or_create(system=system)
        if not system.sensor_data.exists():
            SensorData.objects.create(system=system, temperature=22, gas_value=0, smoke_value=0)
        self.stdout.write(self.style.SUCCESS("Local system ready: " + code))
