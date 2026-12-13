"""
URL configuration for fireguard project.

The `urlpatterns` list routes URLs to views. For more information please see:
    https://docs.djangoproject.com/en/5.1/topics/http/urls/
Examples:
Function views
    1. Add an import:  from my_app import views
    2. Add a URL to urlpatterns:  path('', views.home, name='home')
Class-based views
    1. Add an import:  from other_app.views import Home
    2. Add a URL to urlpatterns:  path('', Home.as_view(), name='home')
Including another URLconf
    1. Import the include() function: from django.urls import include, path
    2. Add a URL to urlpatterns:  path('blog/', include('blog.urls'))
"""
# D:\FIREAPP\fireguard\fireguard\urls.py
from django.contrib import admin
from django.urls import path, include
from django.http import HttpResponse

def home(request):
    # Using the request argument to avoid unused argument warning
    return HttpResponse(f"""
        <h1>Welcome to FireGuard Backend</h1>
        <p>API endpoints are available at <a href="/api/">/api/</a></p>
        <p>Admin interface at <a href="/admin/">/admin/</a></p>
        <p>Your request method is: {request.method}</p>
    """)

urlpatterns = [
    path('admin/', admin.site.urls),
    path('api/', include('appcontrol.urls')),  # ✅ تضمين مسارات التطبيق
    path('', home),
]
