from decimal import Decimal
# pylint: disable=C0114
# pylint: disable=C0115
# pylint: disable=no-member
   
from rest_framework import serializers
from .models import AlertHistory, System, SensorData, EmergencyNumbers, DeviceStatus, Payment
from .models import System


class SystemSerializer(serializers.ModelSerializer):
    class Meta:
        model = System
        fields = ['id', 'system_code', 'created_at']

class SensorDataSerializer(serializers.ModelSerializer):
    system_code = serializers.CharField(write_only=True)
    gas_value = serializers.IntegerField(required=False, default=0)
    smoke_value = serializers.IntegerField(required=False, default=0)
    temperature = serializers.FloatField(required=False, default=0.0)
    fire = serializers.BooleanField(required=False, default=False)


    class Meta:
        model = SensorData
        fields = ['id', 'system_code', 'system', 'temperature', 'fire', 'gas_value', 'smoke_value', 'created_at']
        read_only_fields = ['system', 'created_at']

    def get_temperature(self, obj):
        return obj.get_temperature_float()

    def create(self, validated_data):
        system_code = validated_data.pop('system_code', None)

        # Manual lookup of system with decrypted code
        system = next((s for s in System.objects.all() if str(s.system_code) == system_code), None)
        if not system:
            raise serializers.ValidationError({"system_code": "Invalid system code"})

        return SensorData.objects.create(system=system, **validated_data)

class EmergencyNumbersSerializer(serializers.ModelSerializer):
    class Meta:
        model = EmergencyNumbers
        fields = '__all__'

class DeviceStatusSerializer(serializers.ModelSerializer):
    class Meta:
        model = DeviceStatus
        fields = '__all__'
        read_only_fields = ('system', 'created_at')

    def validate(self, attrs):
        if not isinstance(attrs.get('water_pump'), bool) or not isinstance(attrs.get('air_fan'), bool):
            raise serializers.ValidationError("Device states must be boolean")
        return attrs

class AlertHistorySerializer(serializers.ModelSerializer):
    class Meta:
        model = AlertHistory
        fields = '__all__'
        read_only_fields = ('timestamp', 'system')
        
class PaymentSerializer(serializers.ModelSerializer):
    amount = serializers.DecimalField(max_digits=10, decimal_places=2, min_value=Decimal("0.01"))
    class Meta:
        model = Payment
        fields = '__all__'
        read_only_fields = ['system', 'created_at', 'expires_at']

class SupportMessageSerializer(serializers.ModelSerializer):
    class Meta:
        from .models import SupportMessage
        model = SupportMessage
        fields = ["id", "kind", "email", "message", "created_at"]
        read_only_fields = ["id", "created_at"]

    def validate(self, attrs):
        if attrs.get("kind") == "support" and not attrs.get("email"):
            raise serializers.ValidationError({"email": "Email is required for support."})
        return attrs
