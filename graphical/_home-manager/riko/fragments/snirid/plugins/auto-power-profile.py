import asyncio
import logging
from dbus_fast import BusType
from dbus_fast.aio import MessageBus

from snirid import CachedWindow, NiriEvent, NiriEventT, WindowUpdateEvent, WindowUpdateEventT, snirid

logger = logging.getLogger(snirid.plugin_namespace)

TARGET_APP_IDS = {
  'codium',
}

DEFAULT_PROFILE = 'power-saver'
TARGET_PROFILE = 'balanced'


class PowerProfileManager:
  def __init__(self):
    self.bus = None
    self.power_profiles = None
    self.current_profile = None

  async def connect(self):
    self.bus = await MessageBus(bus_type=BusType.SYSTEM).connect()
    introspection = await self.bus.introspect(
      'org.freedesktop.UPower.PowerProfiles',
      '/org/freedesktop/UPower/PowerProfiles',
    )
    proxy = self.bus.get_proxy_object(
      'org.freedesktop.UPower.PowerProfiles',
      '/org/freedesktop/UPower/PowerProfiles',
      introspection,
    )
    self.power_profiles = proxy.get_interface('org.freedesktop.UPower.PowerProfiles')
    props = proxy.get_interface('org.freedesktop.DBus.Properties')

    self.current_profile = await self.power_profiles.get_active_profile()
    logger.info(f'[DBus] Connected. Initial profile: {self.current_profile}')

    props.on_properties_changed(self._on_props_changed)

  def _on_props_changed(self, iface, changed, invalidated):
    if 'ActiveProfile' in changed:
      self.current_profile = changed['ActiveProfile'].value
      logger.info(f'[DBus] Power profile changed: {self.current_profile}')

  async def set_profile(self, profile: str):
    if profile == self.current_profile:
      return
    if self.current_profile not in {DEFAULT_PROFILE, TARGET_PROFILE}:
      return
    try:
      await self.power_profiles.set_active_profile(profile)
      self.current_profile = profile
      logger.info(f'[DBus] Switched power profile -> {profile}')
    except Exception as e:
      logger.info(f'[DBus] Failed to switch profile to {profile}: {e}')


@snirid.on(WindowUpdateEvent)
async def on_window_update(event: WindowUpdateEvent):
  match event:
    case WindowUpdateEventT(
      data=CachedWindow(window={
        'is_focused': True,
        'app_id': app_id
      }),
      src_event=NiriEventT(name=src_event_name)
    ) if src_event_name in {'WindowFocusChanged', 'WindowOpenedOrChanged'}:
      new_profile = TARGET_PROFILE if app_id in TARGET_APP_IDS else DEFAULT_PROFILE
      await power_mgr.set_profile(new_profile)
    case _:
      pass


@snirid.on('WindowFocusChanged')
async def on_focus_change(event: NiriEvent):
  match event.data:
    case {'id': None}:
      await power_mgr.set_profile(DEFAULT_PROFILE)


power_mgr = PowerProfileManager()
loop = asyncio.get_running_loop()
loop.create_task(power_mgr.connect())
