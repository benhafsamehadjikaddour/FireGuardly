# pylint: disable=C0114
# pylint: disable=C0115
# pylint: disable=C0303
# pylint: disable=C0305
# pylint: disable=import-error,no-name-in-module
from django.db import models
from django.db.models.signals import post_save
from django.dispatch import receiver
from encrypted_model_fields.fields import EncryptedCharField

from django.core.exceptions import ValidationError


class System(models.Model):
    system_code = EncryptedCharField(max_length=255, unique=True)
    created_at = models.DateTimeField(auto_now_add=True)
    camera_ip = models.GenericIPAddressField(null=True, blank=True)
    def clean(self):
        super().clean()
        # Fernet uses random ciphertext, so the SQL unique index cannot compare plaintext.
        if any(item.system_code == self.system_code for item in System.objects.exclude(pk=self.pk)):
            raise ValidationError({"system_code": "This system code already exists."})

    def save(self, *args, **kwargs):
        self.full_clean()
        return super().save(*args, **kwargs)

    def __str__(self):
        return str(self.system_code)


class SensorData(models.Model):
    system = models.ForeignKey(System, on_delete=models.CASCADE, related_name="sensor_data")
    temperature = models.FloatField(null=True, blank=True)  # 🔁 was EncryptedCharField
    fire = models.BooleanField(default=False)
    gas_value = models.IntegerField(null=True, blank=True)  # 🔁 was EncryptedIntegerField
    smoke_value = models.IntegerField(null=True, blank=True)  # 🔁 was EncryptedIntegerField
    created_at = models.DateTimeField(auto_now_add=True)

    def get_temperature_float(self):
        return self.temperature

@receiver(post_save, sender=SensorData)
def create_alert_on_danger(sender, instance, created, **kwargs):
    if created:
        temp_float = instance.get_temperature_float()
        if (
            (temp_float is not None and temp_float >= 45) or
            (instance.smoke_value is not None and 1200 < instance.smoke_value <= 3000) or 
            instance.fire or 
            (instance.gas_value is not None and instance.gas_value > 1200)
        ):
            AlertHistory.objects.create(
                system=instance.system,
                message="DANGER: " + " + ".join(filter(None, [
                    f"Temp {temp_float}°C" if temp_float is not None and temp_float >= 45 else "",
                    "SMOKE" if instance.smoke_value is not None and 1200 < instance.smoke_value <= 3000 else "",
                    "FIRE" if instance.fire else "",
                    "GAS" if instance.gas_value is not None and instance.gas_value > 1200 else ""
                ])),
                is_danger=True
            )

            

class EmergencyNumbers(models.Model):
    system = models.ForeignKey(System, on_delete=models.CASCADE, related_name="emergency_numbers")
    phone_number = models.CharField(max_length=20)
class DeviceStatus(models.Model):
    system = models.OneToOneField(System, on_delete=models.CASCADE, related_name="device_status")
    water_pump = models.BooleanField(default=False)
    air_fan = models.BooleanField(default=False)
    created_at = models.DateTimeField(auto_now_add=True)

class AlertHistory(models.Model):
    system = models.ForeignKey(System, on_delete=models.CASCADE)
    message = models.TextField()
    timestamp = models.DateTimeField(auto_now_add=True)
    is_danger = models.BooleanField(default=True)

    objects = models.Manager()
    
    class Meta:
        ordering = ['-timestamp']
        verbose_name_plural = "Alert Histories"


class Payment(models.Model):
    PLAN_CHOICES = [
        ('app_subscription', 'App Subscription'),
        ('unlimited_numbers', 'Unlimited Numbers'),
        ('cloud_storage', 'Cloud Storage'),
    ]
    system = models.ForeignKey('System', on_delete=models.CASCADE)
    plan_type = models.CharField(max_length=50, choices=PLAN_CHOICES)
    amount = models.DecimalField(max_digits=10, decimal_places=2)
    created_at = models.DateTimeField(auto_now_add=True)
    expires_at = models.DateTimeField()

    def __str__(self):
        return f"{self.system} - {self.plan_type}"   

class SupportMessage(models.Model):
    kind = models.CharField(max_length=10, choices=[("support", "Support"), ("feedback", "Feedback")])
    email = models.EmailField(blank=True)
    message = models.TextField()
    created_at = models.DateTimeField(auto_now_add=True)

    class Meta:
        ordering = ["-created_at"]
