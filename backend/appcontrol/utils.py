# pylint: disable=E1101
# pylint: disable=C0114
# pylint: disable=C0115
# pylint: disable=C0116
# pylint: disable=C0301
# pylint: disable=C0305
# pylint: disable=C0411

# appcontrol/utils.py
from .models import System

def get_system_by_code(code):
    return next((s for s in System.objects.all() if str(s.system_code) == code), None)
