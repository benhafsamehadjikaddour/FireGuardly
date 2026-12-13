# D:\FIREAPP\fireguard\appcontrol\urls.py
# appcontrol is the name of the app
# fireguard is the name of the project
from django.urls import path
from .views import UpdateCameraIP, GetCameraIP,VerifySystemCode, GetSensorData,GetDeviceStatus, UpdateDevices, GetEmergencyNumbers, AddEmergencyNumbers, DeleteEmergencyNumber,Logout, APIRoot, AlertHistoryList ,CreateAlert,ReceiveSensorData, SensorDataHistoryList , CreatePayment, GetPayments

from django.contrib.auth.models import User
from rest_framework.decorators import api_view, permission_classes
from rest_framework.permissions import IsAdminUser
from .views import SubmitSupportMessage
from rest_framework.response import Response
import os
@api_view(['POST'])
@permission_classes([IsAdminUser])
def create_first_admin(request):
    # Safety check - only allow if no users exist
    if User.objects.exists():
        return Response({"error": "Admin already exists"}, status=400)
    
    User.objects.create_superuser(
        username=os.getenv('ADMIN_USER'),
        password=os.getenv('ADMIN_PASS'),
        email=os.getenv('ADMIN_EMAIL')
    )
    return Response({"success": "First admin created"})

urlpatterns = [
    path("support-messages/", SubmitSupportMessage.as_view(), name="support-messages"),
    path('create-first-admin/', create_first_admin),
    path('', APIRoot.as_view(), name='api-root'),
    path('verify-system-code/', VerifySystemCode.as_view(), name='verify-system-code'),
    path('get-sensor-data/<str:system_code>/', GetSensorData.as_view(), name='get-sensor-data'),
    path('get-device-status/<str:system_code>/', GetDeviceStatus.as_view(), name='get-device-status'),
    path('update-devices/<str:system_code>/', UpdateDevices.as_view(), name='update-devices'),
    path('get-emergency-numbers/<str:system_code>/', GetEmergencyNumbers.as_view(), name='get-emergency-numbers'),  # ✅ تأكد من صحة الرابط
    path('add-emergency-numbers/<str:system_code>/', AddEmergencyNumbers.as_view(), name='add-emergency-numbers'),
    path('delete-emergency-number/<str:system_code>/', DeleteEmergencyNumber.as_view(), name='delete-emergency-number'),
    path('alert-history/<str:system_code>/', AlertHistoryList.as_view(), name='alert-history'),
    path('create-alert/<str:system_code>/', CreateAlert.as_view(), name='create-alert'),
    path('logout/', Logout.as_view(), name='logout'),
    path('receive-sensor-data/', ReceiveSensorData.as_view(), name='receive-sensor-data'),
    path('sensor-history/<str:system_code>/', SensorDataHistoryList.as_view(), name='sensor-history'), 
    path('update-camera-ip/<str:system_code>/', UpdateCameraIP.as_view(), name='update-camera-ip'),
    path('get-camera-ip/<str:system_code>/', GetCameraIP.as_view(), name='get-camera-ip'),
    path('create-payment/<str:system_code>/', CreatePayment.as_view(), name='create-payment'),
    path('get-payments/<str:system_code>/', GetPayments.as_view(), name='get-payments'),

]
