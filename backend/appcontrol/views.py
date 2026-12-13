from django.utils import timezone
from django.contrib.auth import logout as session_logout
from rest_framework.exceptions import NotFound
from rest_framework import serializers as fields
# pylint: disable=E1101
# pylint: disable=C0114
# pylint: disable=C0115
# pylint: disable=C0116
# pylint: disable=C0301
# pylint: disable=C0305
# pylint: disable=C0411

from django.shortcuts import get_object_or_404
from rest_framework.response import Response
from rest_framework.views import APIView
from rest_framework import status
from appcontrol import serializers
from .models import System, SensorData, EmergencyNumbers, DeviceStatus, AlertHistory , Payment
from appcontrol.serializers import AlertHistorySerializer, SensorDataSerializer
from rest_framework.permissions import AllowAny

from rest_framework.reverse import reverse
from rest_framework import generics
from rest_framework.throttling import UserRateThrottle
from datetime import datetime , timedelta
from rest_framework.exceptions import ValidationError
from .utils import get_system_by_code  # ✅
from .serializers import PaymentSerializer


class ReceiveSensorData(APIView):
    def post(self, request):
        serializer = SensorDataSerializer(data=request.data)
        if serializer.is_valid():
            data = serializer.save()
            system_code = request.data.get('system_code')
            
            # Get float value for temperature
            temperature_float = data.get_temperature_float()
            
            print(f"Checking hazards for system {system_code}")
            print(f"Temp: {temperature_float}, Smoke Value: {data.smoke_value}, Fire: {data.fire}, Gas Value: {data.gas_value}")
            
            return Response(serializer.data, status=status.HTTP_201_CREATED)
        return Response(serializer.errors, status=status.HTTP_400_BAD_REQUEST)
    
class APIRoot(APIView):
    """
    API Root View that lists all available endpoints
    """
    def get(self, request):
        return Response({
            "message": "Welcome to FireGuard API",
            "endpoints": {
                "verify-system-code": reverse('verify-system-code', request=request),
                "get-sensor-data": reverse('get-sensor-data', request=request, kwargs={'system_code': 'YOUR_SYSTEM_CODE'}),
                "get-device-status": reverse('get-device-status', request=request, kwargs={'system_code': 'YOUR_SYSTEM_CODE'}),
                "update-devices": reverse('update-devices', request=request, kwargs={'system_code': 'YOUR_SYSTEM_CODE'}),
                "emergency-numbers": {
                    "get": reverse('get-emergency-numbers', request=request, kwargs={'system_code': 'YOUR_SYSTEM_CODE'}),
                    "add": reverse('add-emergency-numbers', request=request, kwargs={'system_code': 'YOUR_SYSTEM_CODE'}),
                    "delete": reverse('delete-emergency-number', request=request, kwargs={'system_code': 'YOUR_SYSTEM_CODE'})
                },
                "logout": reverse('logout', request=request)
            }
        })
        
# ✅ التحقق من كود النظام

class VerifySystemCode(APIView):
    permission_classes = [AllowAny]

    def post(self, request):
        code = request.data.get('code', '')
        if not isinstance(code, str):
            return Response({'error': 'Code must be a string'}, status=400)
        code = code.strip()
        if not code:
            return Response({"error": "Code is required"}, status=status.HTTP_400_BAD_REQUEST)

        system = get_system_by_code(code)
        if system:
            return Response({
                "message": "System code verified successfully",
                "isValid": True,
                "system_id": system.id
            })
        return Response({"message": "Invalid system code", "isValid": False}, status=404)




            
# ✅ الحصول على بيانات المستشعرات
class GetSensorData(APIView):
    def get(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=404)

        sensor_data = SensorData.objects.filter(system=system).order_by('-created_at').first()
        if not sensor_data:
            return Response({"error": "No sensor data found"}, status=404)

        return Response({
            "message": "Sensor data retrieved successfully",
            "data": {
                "temperature": sensor_data.temperature,
                "fire": sensor_data.fire,
                "gas_value": sensor_data.gas_value,
                "smoke_value": sensor_data.smoke_value,
                "created_at": sensor_data.created_at
            }
        }, status=200)


class GetDeviceStatus(APIView):
    def get(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=404)

        device_status = DeviceStatus.objects.filter(system=system).first()
        if not device_status:
            return Response({"error": "No device status found"}, status=404)

        return Response({
            "message": "Device status retrieved successfully",
            "water_pump": device_status.water_pump,
            "air_fan": device_status.air_fan
        }, status=200)


# ✅ تحديث حالة الأجهزة
class UpdateDevices(APIView):
    throttle_classes = [UserRateThrottle]

    def post(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=404)

        values = serializers.DeviceStatusSerializer(data=request.data)
        values.is_valid(raise_exception=True)
        water_pump = values.validated_data['water_pump']
        air_fan = values.validated_data['air_fan']

        device_status, created = DeviceStatus.objects.update_or_create(
            system=system,
            defaults={'water_pump': water_pump, 'air_fan': air_fan}
        )

        return Response({
            "message": "Devices updated successfully",
            "water_pump": device_status.water_pump,
            "air_fan": device_status.air_fan
        }, status=200)




# ✅ الحصول على أرقام الطوارئ
class GetEmergencyNumbers(APIView):
    def get(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"message": "System not found"}, status=404)

        emergency_numbers = EmergencyNumbers.objects.filter(system=system)
        numbers_list = [num.phone_number for num in emergency_numbers]

        return Response({"numbers": numbers_list}, status=200)


    

# ✅ إضافة أرقام الطوارئ
class AddEmergencyNumbers(APIView):
    def post(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"message": "System not found"}, status=404)

        numbers = request.data.get('numbers', [])
        if not isinstance(numbers, list):
            return Response({"error": "Invalid data format. Expected a list."}, status=400)
        if not numbers:
            return Response({"error": "No numbers provided"}, status=400)

        if any(not isinstance(n, str) or not n.strip() or len(n) > 20 for n in numbers):
            return Response({'error': 'Numbers must be non-empty strings up to 20 characters'}, status=400)
        for number in numbers:
            EmergencyNumbers.objects.get_or_create(system=system, phone_number=number)

        return Response({"message": "Emergency numbers added successfully"}, status=200)


# ✅ حذف رقم طوارئ
class DeleteEmergencyNumber(APIView):
    def post(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=404)

        number = request.data.get('number')
        if not isinstance(number, str) or not number.strip():
            return Response({"error": "No valid number provided"}, status=400)

        deleted_count, _ = EmergencyNumbers.objects.filter(system=system, phone_number=number).delete()
        if deleted_count == 0:
            return Response({"error": "Number not found"}, status=404)

        return Response({"message": "Emergency number deleted successfully"}, status=200)

        
class AlertHistoryList(generics.ListAPIView):
    serializer_class = AlertHistorySerializer

    def get_queryset(self):
        system_code = self.kwargs['system_code']
        system = get_system_by_code(system_code)
        if not system:
            raise NotFound("System not found")
        return AlertHistory.objects.filter(system=system).order_by('-timestamp')
#[:100]   Limit to 100 most recent

class CreateAlert(generics.CreateAPIView):
    queryset = AlertHistory.objects.all()
    serializer_class = AlertHistorySerializer

    def perform_create(self, serializer):
        system_code = self.kwargs['system_code']
        system = get_system_by_code(system_code)
        if not system:
            raise NotFound("System not found")
        serializer.save(system=system)



class Logout(APIView):
    def post(self, request):
        try:
            session_logout(request)
            response = Response({"message": "Logged out successfully"}, status=status.HTTP_200_OK)
            response.delete_cookie("sessionid")  # حذف الجلسة إذا كنت تستخدم `Session Authentication`
            return response
        except Exception as e:
            return Response({"error": str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR)

from datetime import datetime
from rest_framework.exceptions import ValidationError

class SensorDataHistoryList(generics.ListAPIView):
    serializer_class = SensorDataSerializer  # This already uses get_temperature_float() via the serializer

    def get_queryset(self):
        system_code = self.kwargs['system_code']
        system = get_system_by_code(system_code)
        if not system:
            raise NotFound("System not found")
        queryset = SensorData.objects.filter(system=system)

        from_date_str = self.request.query_params.get('from')
        to_date_str = self.request.query_params.get('to')

        try:
            if from_date_str:
                from_date = datetime.fromisoformat(from_date_str)
                if timezone.is_naive(from_date):
                    from_date = timezone.make_aware(from_date)
                queryset = queryset.filter(created_at__gte=from_date)

            if to_date_str:
                to_date = datetime.fromisoformat(to_date_str)
                if timezone.is_naive(to_date):
                    to_date = timezone.make_aware(to_date)
                queryset = queryset.filter(created_at__lte=to_date)
        except ValueError:
            raise ValidationError("❌ Invalid date format. Use ISO 8601 like 2025-04-25T00:00:00")

        return queryset.order_by('created_at')


class UpdateCameraIP(APIView):
    def post(self, request, system_code):
        ip = request.data.get("ip")
        if not ip:
            return Response({"error": "IP address is required"}, status=400)

        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=404)

        ip = fields.IPAddressField().run_validation(ip)
        system.camera_ip = ip
        system.save()

        return Response({"message": "Camera IP updated successfully"}, status=200)

class GetCameraIP(APIView):
    def get(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=status.HTTP_404_NOT_FOUND)

        return Response({"camera_ip": system.camera_ip}, status=status.HTTP_200_OK)
    
    
# ✅ Create payment (fake but stored in DB)
class CreatePayment(APIView):
    def post(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=404)

        serializer = PaymentSerializer(data=request.data)
        serializer.is_valid(raise_exception=True)
        payment = serializer.save(system=system, expires_at=timezone.now() + timedelta(days=365))

        return Response(PaymentSerializer(payment).data, status=201)

# ✅ Fetch user's purchased plans
class GetPayments(APIView):
    def get(self, request, system_code):
        system = get_system_by_code(system_code)
        if not system:
            return Response({"error": "System not found"}, status=404)

        payments = Payment.objects.filter(system=system)
        return Response(PaymentSerializer(payments, many=True).data, status=200)

class SubmitSupportMessage(generics.CreateAPIView):
    serializer_class = serializers.SupportMessageSerializer
    throttle_classes = [UserRateThrottle]
