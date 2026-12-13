# pylint: disable=no-member
# pylint: disable=import-error,no-name-in-module

from django.contrib import admin
from django.db.models import Q
from .models import System, SensorData, EmergencyNumbers, DeviceStatus, AlertHistory

class BaseAdmin(admin.ModelAdmin):
    list_per_page = 20
    save_on_top = True

    def get_search_results(self, request, queryset, search_term):
        # Related encrypted codes cannot be matched by SQL LIKE.
        if "system__system_code" not in self.search_fields or not search_term:
            return super().get_search_results(request, queryset, search_term)
        system_ids = [s.pk for s in System.objects.all() if search_term.lower() in str(s.system_code).lower()]
        condition = Q(system_id__in=system_ids)
        for field in self.search_fields:
            if field != "system__system_code":
                condition |= Q(**{field + "__icontains": search_term})
        return queryset.filter(condition), False

class SystemFilter(admin.SimpleListFilter):
    title = 'System'
    parameter_name = 'system'

    def lookups(self, request, model_admin):
        systems = System.objects.all()
        return [(system.id, str(system)) for system in systems]

    def queryset(self, request, queryset):
        if self.value():
            return queryset.filter(system__id=self.value())
        return queryset

@admin.register(System)
class SystemAdmin(BaseAdmin):
    list_display = ('id', 'system_code', 'created_at')
    search_fields = ()  # we'll search manually

    def get_search_results(self, request, queryset, search_term):
        try:
            filtered = [s.id for s in queryset if search_term.lower() in str(s.system_code).lower()]
            return queryset.filter(id__in=filtered), False
        except:
            return queryset.none(), False

    # ✅ Auto create SensorData + DeviceStatus when a System is created
    def save_model(self, request, obj, form, change):
        is_new = obj.pk is None
        super().save_model(request, obj, form, change)
        if is_new:
            SensorData.objects.create(
                system=obj,
                temperature=0.0,
                gas_value=0,
                smoke_value=0,
                fire=False
            )
            DeviceStatus.objects.create(
                system=obj,
                water_pump=False,
                air_fan=False
            )

@admin.register(SensorData)
class SensorDataAdmin(BaseAdmin):
    list_display = ('id', 'system', 'temperature', 'smoke_value', 'fire', 'gas_value', 'created_at')
    list_filter = (SystemFilter, 'created_at', 'fire')
    search_fields = ('system__system_code',)
    ordering = ('-created_at',)

    def get_queryset(self, request):
        return super().get_queryset(request).select_related('system')

@admin.register(EmergencyNumbers)
class EmergencyNumbersAdmin(BaseAdmin):
    list_display = ('id', 'system', 'formatted_phone')
    list_filter = (SystemFilter,)
    search_fields = ('system__system_code', 'phone_number')

    def formatted_phone(self, obj):
        return obj.phone_number
    formatted_phone.short_description = "Phone"

    def get_queryset(self, request):
        return super().get_queryset(request).select_related('system')

@admin.register(DeviceStatus)
class DeviceStatusAdmin(BaseAdmin):
    list_display = ('id', 'system', 'water_pump', 'air_fan', 'created_at')
    list_filter = (SystemFilter, 'created_at', 'water_pump', 'air_fan')
    search_fields = ('system__system_code',)
    ordering = ('-created_at',)

    def get_queryset(self, request):
        return super().get_queryset(request).select_related('system')

@admin.register(AlertHistory)
class AlertHistoryAdmin(BaseAdmin):
    list_display = ('id', 'system', 'truncated_message', 'danger_icon', 'timestamp')
    list_filter = (SystemFilter, 'is_danger', 'timestamp')
    search_fields = ('system__system_code', 'message')
    ordering = ('-timestamp',)
    date_hierarchy = 'timestamp'

    def truncated_message(self, obj):
        return obj.message[:50] + "..." if len(obj.message) > 50 else obj.message
    truncated_message.short_description = "Message"

    @admin.display(description='Danger')
    def danger_icon(self, obj):
        return "⚠️" if obj.is_danger else "✅"

    def get_queryset(self, request):
        return super().get_queryset(request).select_related('system')


from .models import SupportMessage

@admin.register(SupportMessage)
class SupportMessageAdmin(BaseAdmin):
    list_display = ("kind", "email", "created_at")
    list_filter = ("kind", "created_at")
    search_fields = ("email", "message")
    readonly_fields = ("created_at",)
