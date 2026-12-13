from django.core.exceptions import ValidationError
from django.core.cache import cache
from django.utils import timezone
from rest_framework.test import APITestCase
from .models import System, SensorData, DeviceStatus, AlertHistory, SupportMessage


class LocalApiTests(APITestCase):
    def setUp(self):
        cache.clear()
        self.system = System.objects.create(system_code="local-test")
        self.other = System.objects.create(system_code="other-system")
        DeviceStatus.objects.create(system=self.system)

    def post(self, path, data):
        return self.client.post("/api/" + path, data, format="json")

    def test_login_and_invalid_payloads(self):
        self.assertTrue(self.post("verify-system-code/", {"code": " local-test "}).data["isValid"])
        for code in [None, [], 12, ""]:
            self.assertEqual(self.post("verify-system-code/", {"code": code}).status_code, 400)
        self.assertEqual(self.post("verify-system-code/", {"code": "unknown"}).status_code, 404)

    def test_encrypted_code_duplicate_rejected(self):
        with self.assertRaises(ValidationError):
            System.objects.create(system_code="local-test")

    def test_sensor_ingest_history_and_isolation(self):
        response = self.post("receive-sensor-data/", {"system_code": "local-test", "temperature": 46, "gas_value": 1201})
        self.assertEqual(response.status_code, 201)
        latest = self.client.get("/api/get-sensor-data/local-test/").data["data"]
        self.assertEqual(latest["temperature"], 46)
        history = self.client.get("/api/sensor-history/local-test/?from=2020-01-01T00:00:00Z&to=2099-01-01T00:00:00Z")
        self.assertEqual(len(history.data), 1)
        self.assertEqual(self.client.get("/api/sensor-history/other-system/").data, [])
        self.assertEqual(self.client.get("/api/sensor-history/local-test/?from=bad").status_code, 400)
        self.assertEqual(self.client.get("/api/sensor-history/missing/").status_code, 404)
        self.assertEqual(self.post("receive-sensor-data/", {"system_code": "missing"}).status_code, 400)

    def test_hazard_boundaries_match_dashboard(self):
        for smoke, gas, temp, fire, expected in [(15,0,44,False,False),(1200,1200,44,False,False),(1201,0,44,False,True),(3000,0,44,False,True),(3001,0,44,False,False),(0,1201,44,False,True),(0,0,45,False,True),(0,0,0,True,True)]:
            with self.subTest(smoke=smoke, gas=gas, temp=temp, fire=fire):
                AlertHistory.objects.all().delete()
                SensorData.objects.create(system=self.system, smoke_value=smoke, gas_value=gas, temperature=temp, fire=fire)
                self.assertEqual(AlertHistory.objects.exists(), expected)
                if expected:
                    self.assertNotEqual(AlertHistory.objects.get().message, "DANGER: ")

    def test_device_control_and_validation(self):
        for pump, fan in [(True,False),(False,True)]:
            response = self.post("update-devices/local-test/", {"water_pump": pump, "air_fan": fan})
            self.assertEqual(response.status_code, 200)
            self.assertEqual(self.client.get("/api/get-device-status/local-test/").data["water_pump"], pump)
        self.assertEqual(DeviceStatus.objects.filter(system=self.system).count(), 1)
        self.assertEqual(self.post("update-devices/local-test/", {"water_pump": "bad", "air_fan": False}).status_code, 400)

    def test_alert_creation_uses_url_system(self):
        response = self.post("create-alert/local-test/", {"message": "Test", "is_danger": True, "system": self.other.pk})
        self.assertEqual(response.status_code, 201)
        self.assertEqual(AlertHistory.objects.get().system, self.system)
        self.assertEqual(self.post("create-alert/missing/", {"message": "Test"}).status_code, 404)

    def test_contacts(self):
        self.assertEqual(self.post("add-emergency-numbers/local-test/", {"numbers": ["+213123456789"]}).status_code, 200)
        self.post("add-emergency-numbers/local-test/", {"numbers": ["+213123456789"]})
        self.assertEqual(self.client.get("/api/get-emergency-numbers/local-test/").data["numbers"], ["+213123456789"])
        self.assertEqual(self.post("add-emergency-numbers/local-test/", {"numbers": [None]}).status_code, 400)
        self.assertEqual(self.post("delete-emergency-number/local-test/", {"number": "+213123456789"}).status_code, 200)

    def test_camera_validation(self):
        self.assertEqual(self.post("update-camera-ip/local-test/", {"ip": "192.168.1.20"}).status_code, 200)
        self.assertEqual(self.client.get("/api/get-camera-ip/local-test/").data["camera_ip"], "192.168.1.20")
        self.assertEqual(self.post("update-camera-ip/local-test/", {"ip": "bad-ip"}).status_code, 400)

    def test_payments(self):
        response = self.post("create-payment/local-test/", {"plan_type": "app_subscription", "amount": "3500.00"})
        self.assertEqual(response.status_code, 201)
        self.assertEqual(response.data["amount"], "3500.00")
        for amount in [None, {}, "NaN", "Infinity", -1, 0]:
            self.assertEqual(self.post("create-payment/local-test/", {"plan_type": "app_subscription", "amount": amount}).status_code, 400)
        self.assertEqual(self.post("create-payment/local-test/", {"plan_type": "bad", "amount": 12}).status_code, 400)
        self.assertEqual(len(self.client.get("/api/get-payments/local-test/").data), 1)

    def test_local_support_and_feedback(self):
        for kind, email in [("support", "test@example.com"),("feedback", "")]:
            self.assertEqual(self.post("support-messages/", {"kind":kind,"email":email,"message":"Local test"}).status_code, 201)
        self.assertEqual(SupportMessage.objects.count(), 2)
        self.assertEqual(self.post("support-messages/", {"kind":"support","message":"Test"}).status_code, 400)
        self.assertEqual(self.client.get("/api/support-messages/").status_code, 405)

    def test_admin_bootstrap_is_not_public(self):
        self.assertIn(self.post("create-first-admin/", {}).status_code, [401, 403])

    def test_local_cors_and_root(self):
        self.assertEqual(self.client.get("/api/").status_code, 200)
        response = self.client.options("/api/verify-system-code/", HTTP_ORIGIN="http://localhost:8080", HTTP_ACCESS_CONTROL_REQUEST_METHOD="POST")
        self.assertEqual(response["access-control-allow-origin"], "http://localhost:8080")
        response = self.client.options("/api/verify-system-code/", HTTP_ORIGIN="https://example.com", HTTP_ACCESS_CONTROL_REQUEST_METHOD="POST")
        self.assertNotIn("access-control-allow-origin", response)
